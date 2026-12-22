class_name M4Ops
extends RefCounted
## The 12 reusable M4 Lite voxel builder operations (STRUCTURES.md §11, STYLE_RULES.md).
##
## Ops:
##   anvil, carved_post, charcoal_clamp, forge_hearth, headframe, market_cross,
##   millstones, net_rack, price_board, saw_frame, stone_arch_bridge, waterwheel
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above the floor surface.
##   - `opts` accepts:
##       facing: Vector3i (cardinal unit vector, default (0, 0, 1) = south/+Z)
##       materials: Dictionary of role -> StringName palette group overrides
##       seed: int (deterministic variation; no randf/randi!)
##       ...plus op-specific parameters (e.g. radius, span, height, overshot, standalone, prices).
##   - Every op returns {op, origin, facing, bounds: AABB, use_points: Array, anchors: Dictionary, voxels: int}.
##   - Every solid voxel placed by every op is 6-connected to its grounded base (zero floating voxels).

const OP_NAMES: Array[StringName] = [
	&"anvil",
	&"carved_post",
	&"charcoal_clamp",
	&"forge_hearth",
	&"headframe",
	&"market_cross",
	&"millstones",
	&"net_rack",
	&"price_board",
	&"saw_frame",
	&"stone_arch_bridge",
	&"waterwheel",
]


static func place(op_name: StringName, vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	match op_name:
		&"anvil": return anvil(vol, pal, origin, opts)
		&"carved_post": return carved_post(vol, pal, origin, opts)
		&"charcoal_clamp": return charcoal_clamp(vol, pal, origin, opts)
		&"forge_hearth": return forge_hearth(vol, pal, origin, opts)
		&"headframe": return headframe(vol, pal, origin, opts)
		&"market_cross": return market_cross(vol, pal, origin, opts)
		&"millstones": return millstones(vol, pal, origin, opts)
		&"net_rack": return net_rack(vol, pal, origin, opts)
		&"price_board": return price_board(vol, pal, origin, opts)
		&"saw_frame": return saw_frame(vol, pal, origin, opts)
		&"stone_arch_bridge": return stone_arch_bridge(vol, pal, origin, opts)
		&"waterwheel": return waterwheel(vol, pal, origin, opts)
		_:
			push_error("M4Ops: unknown op %s" % op_name)
			return {}


# ===================================================================== helpers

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
		sz = v.get_size()
		var fac: Vector3i = opts.get("facing", Vector3i(0, 0, 1))
		if absi(fac.x) + absi(fac.z) != 1:
			fac = Vector3i(0, 0, 1)
		f = Vector3i(fac.x, 0, fac.z)
		r = Vector3i(f.z, 0, -f.x)
		mats = opts.get("materials", {})
		seed_val = int(opts.get("seed", 1))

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
		var g: Array = pal.groups[group]
		return g[clampi(idx, 0, g.size() - 1)]

	func pick(group: StringName, p: Vector3i) -> int:
		return pal.pick(group, p.x, p.y, p.z)

	func timber(p: Vector3i, vertical: bool, group := &"") -> int:
		var gn: StringName = group if group != &"" else grp(&"timber", [&"oak", &"dtimber", &"wood"])
		var g: Array = pal.groups[gn]
		var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
		var idx := 0 if n > 0.75 else (mini(2, g.size() - 1) if n < 0.12 else mini(1, g.size() - 1))
		return g[idx]

	func stone(p: Vector3i, group := &"") -> int:
		var gn: StringName = group if group != &"" else grp(&"stone", [&"ashlar", &"dstone", &"stone"])
		if pal.groups.has(&"mortar"):
			return Masonry.ashlar(pal, p.x, p.y, p.z, gn)
		return pal.pick(gn, p.x, p.y, p.z)

	func put_w(p: Vector3i, id: int) -> void:
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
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

	## 6-connected line between two local points (steps one axis at a time so zero diagonal gaps).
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


# ===================================================================== 1. anvil

## Blacksmith's anvil on a heavy iron-hooped timber block (~14 x 13 x 9 vox, working face at y+11 = 12 vox = 0.75 m).
static func anvil(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var wood_g := c.grp(&"bark", [&"bark", &"oak", &"wood"])
	var core_g := c.grp(&"plank", [&"plank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var hot_g := c.grp(&"ember", [&"hot", &"ember", &"lamp"])
	# Grounded octagonal oak stump block (y = -1..5), bound with twin iron hoops (human waist/knuckle height per SCALE.md §6).
	for y in range(-1, 6):
		for lz in range(-4, 5):
			for lx in range(-4, 5):
				if absi(lx) + absi(lz) > 6:
					continue
				var edge := absi(lx) == 4 or absi(lz) == 4 or absi(lx) + absi(lz) == 6
				if edge and (y == 1 or y == 4):
					c.put_g(lx, y, lz, iron_g, 0)
				elif y == 5 and not edge:
					c.put_g(lx, y, lz, core_g, 0 if (lx + lz) % 2 == 0 else 1)  # cut end-grain
				else:
					c.put_g(lx, y, lz, wood_g, 1 if edge else 0)
	# Anvil foot plate (y = 6..7)
	for y in range(6, 8):
		for lz in range(-2, 3):
			for lx in range(-4, 5):
				c.put_g(lx, y, lz, iron_g, 0)
	# Narrowed waist (y = 8)
	for lz in range(-1, 2):
		for lx in range(-3, 4):
			c.put_g(lx, 8, lz, iron_g, 0)
	# Broad flat working face (y = 9..11, lx = -5..4 -> top surface at y+11 = 12 vox above floor!)
	for y in range(9, 12):
		for lz in range(-2, 3):
			for lx in range(-5, 5):
				var top_lit := y == 11 and absi(lz) <= 1
				c.put_g(lx, y, lz, iron_g, 1 if top_lit else 0)
	# Hardy hole dark indent on heel (lx = -4, lz = 0, y = 11)
	c.put_g(-4, 11, 0, c.grp(&"dark", [&"dark", &"iron"]), 0)
	# Tapering conical bick / horn projecting +right (lx = 5..8)
	for lx in range(5, 9):
		var hw := 2 if lx == 5 else (1 if lx <= 7 else 0)
		var ylo := 9 if lx <= 6 else 10
		for y in range(ylo, 12):
			for lz in range(-hw, hw + 1):
				c.put_g(lx, y, lz, iron_g, 1 if y == 11 else 0)
	# Subtle craft detail: smith's hammer resting on the front-left corner of the stump (y = 6)
	for lx in range(-3, 2):
		c.put_g(lx, 6, 3, core_g, 2)
	for lz in range(2, 5):
		c.put_g(2, 6, lz, iron_g, 1)
	# Glowing hot billet being worked on the face if opts.hot (default true)
	if bool(opts.get("hot", true)):
		for lx in range(-1, 3):
			c.put_g(lx, 12, 0, hot_g if lx >= 0 else iron_g, 0)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"anvil")


# ===================================================================== 2. forge_hearth

## Blacksmith's stone/brick hearth with coal bed, glowing embers, side cheeks, and tapered hood/flue.
## Back rests at lz = -6, front face at lz = +5, width lx = -11..11 (23 wide x 12 deep x 40 tall).
static func forge_hearth(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"dstone", &"stone"])
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var char_g := c.grp(&"char", [&"char", &"dark", &"dstone"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var hood_top: int = int(opts.get("hood_top", 40))
	var use_brick := stone_g == &"brick" and pal.groups.has(&"mortar")
	var mat_stone := func(p: Vector3i) -> int:
		if use_brick:
			return Masonry.brick(pal, p.x, p.y, p.z, stone_g)
		return c.stone(p, stone_g)

	# Grounded masonry hearth table base (y = -2..12) with arched fuel-storage recess underneath front!
	for y in range(-2, 13):
		for lz in range(-6, 6):
			for lx in range(-11, 12):
				var recess := y >= 0 and y <= 7 and absi(lx) <= 5 and lz >= -2
				if recess:
					# Stacked charcoal/fuel inside under-hearth bay rising monotonically from floor y=0 (zero floaters)
					if absi(lx) <= 4 and lz <= 2:
						var h_coal := int(VoxelVolume.hash3(lx + c.seed_val, 31, lz) * 3.4)
						if y < h_coal:
							c.put_g(lx, y, lz, char_g, 0)
					continue
				var p := c.lp(lx, y, lz)
				c.put_w(p, mat_stone.call(p))
	# Firebed rim (y = 13..14) + recessed glowing coal pile in center (lx = -6..6, lz = -3..3)
	for lz in range(-6, 6):
		for lx in range(-11, 12):
			var in_bed := absi(lx) <= 6 and lz >= -3 and lz <= 3
			var p := c.lp(lx, 13, lz)
			if not in_bed:
				c.put_w(p, mat_stone.call(p))
				if lz == 5 or absi(lx) == 11 or lz == -6:
					c.put_g(lx, 14, lz, iron_g, 0)  # iron hearth lip guard
			else:
				var d := Vector2(lx / 6.0, lz / 3.0).length()
				var h := VoxelVolume.hash3(lx + c.seed_val, 13, lz)
				if d < 0.72:
					c.put_g(lx, 13, lz, ember_g, 0 if h > 0.45 else 1)
					if d < 0.45 and h > 0.2:
						c.put_g(lx, 14, lz, ember_g, 0)
				else:
					c.put_g(lx, 13, lz, char_g, 0)
	# Heavy back wall (lz = -6..-4) and flanking cheek piers (lx = -11..-8, 8..11) rising to y = 26
	for y in range(13, 27):
		for lz in range(-6, 5):
			for lx in range(-11, 12):
				var back := lz <= -4
				var cheek := (lx <= -8 or lx >= 8) and lz <= 3
				if back or cheek:
					var p := c.lp(lx, y, lz)
					c.put_w(p, mat_stone.call(p))
	# Proud iron & timber lintel mantel bar across front at y = 24..26
	for lx in range(-11, 12):
		c.put_g(lx, 24, 4, iron_g, 1)
		for y in range(25, 27):
			var p := c.lp(lx, y, 4)
			c.put_w(p, c.timber(p, false, timber_g))
			c.put_g(lx, y, 5, iron_g, 0)
	# Tapered masonry/iron chimney hood from y = 26 up to hood_top (6-connected solid shell)
	for y in range(26, hood_top + 1):
		var dy := y - 26
		var hx := maxi(4, 11 - dy / 2)
		var fz := maxi(-1, 4 - dy / 3)
		for lz in range(-6, fz + 1):
			for lx in range(-hx, hx + 1):
				var shell := absi(lx) >= hx - 1 or lz <= -5 or lz >= fz - 1 or y == 26
				if shell:
					var p := c.lp(lx, y, lz)
					c.put_w(p, mat_stone.call(p))
	# Side iron tool hooks (tongs & poker) hanging solidly from the right cheek
	for y in range(15, 23):
		c.put_g(12, y, 1, iron_g, 1 if y > 20 else 0)
	c.put_g(12, 22, 0, iron_g, 0)
	c.anchors[&"hearth"] = c.lp(0, 16, 0)
	c.anchors[&"light"] = {pos = Vector3(c.lp(0, 18, 2)), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"forge_hearth")


# ===================================================================== 3. carved_post

## Sacred / boundary carved timber totem post on mossy stone cairn base (h = 36..42 vox).
static func carved_post(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var hgt: int = int(opts.get("height", 36))
	var timber_g := c.grp(&"timber", [&"oldbark", &"oak", &"pinebark", &"dtimber"])
	var stone_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone", &"dstone"])
	var moss_g := c.grp(&"moss", [&"deepmoss", &"moss", &"dmoss"])
	# Non-swaying, non-glowing cloth ribbon material (STYLE_RULES §3.4: cloth/props NEVER sway or glow!).
	var ribbon_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint", &"canvas"])
	var dark_g := c.grp(&"dark", [&"dark", &"iron"])
	var glow_g := c.grp(&"glow", [&"fungus", &"lamp", &"ember"])

	# Grounded mossy stone collar base (y = -2..2, r = 4)
	for y in range(-2, 3):
		var rr := 4.4 - maxf(0.0, float(y)) * 0.7
		for lz in range(-5, 6):
			for lx in range(-5, 6):
				if Vector2(lx, lz).length() <= rr:
					var top_moss := y == 2 and VoxelVolume.hash3(lx + c.seed_val, y, lz) > 0.45
					c.put_g(lx, y, lz, moss_g if top_moss else stone_g)
	# Chamfered 4x4 timber shaft (y = 0..hgt-6) with recessed carved bands every 6 vox
	for y in range(0, hgt - 5):
		var band := posmod(y, 6) == 0 and y >= 6
		for lz in range(-2, 2):
			for lx in range(-2, 2):
				var corner := (lx == -2 or lx == 1) and (lz == -2 or lz == 1)
				if corner and (band or y > hgt - 12):
					continue
				if band and (lx == -2 or lx == 1 or lz == -2 or lz == 1):
					c.put_g(lx, y, lz, dark_g, 0)
				else:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.timber(p, true, timber_g))
	# Projecting front offering shelf at y = 13..14 with small offering candle/herb
	for lx in range(-2, 2):
		for lz in range(2, 5):
			var p := c.lp(lx, 13, lz)
			c.put_w(p, c.timber(p, false, timber_g))
	c.put_g(-1, 14, 3, c.grp(&"wax", [&"linen", &"canvas"]), 0)
	c.put_g(-1, 15, 3, glow_g, 0)
	c.put_g(0, 14, 3, moss_g, 0)
	# Draped ritual cloth ribbons clinging solidly to left/right sides (y = 18..25, non-swaying cloth!)
	for y in range(18, 26):
		c.put_g(-3, y, 0, ribbon_g, 0 if y % 2 == 0 else 1)
		if y >= 20:
			c.put_g(2, y, 0, ribbon_g, 0)
	# Carved spirit mask & horned / crescent finial at top (y = hgt-6..hgt)
	var fy := hgt - 6
	for y in range(fy, fy + 5):
		for lz in range(-2, 2):
			for lx in range(-2, 2):
				c.put_g(lx, y, lz, timber_g, 0)
	# Glowing/carved eyes on front face (lz = 2)
	c.put_g(-2, fy + 2, 2, glow_g, 0)
	c.put_g(1, fy + 2, 2, glow_g, 0)
	c.put_g(-1, fy + 1, 2, dark_g, 0)
	c.put_g(0, fy + 1, 2, dark_g, 0)
	# Symmetric stepped antler/crescent horns (strictly 6-connected upward & outward!)
	for side: int in [-1, 1]:
		var sx := -2 if side < 0 else 1
		c.put_g(sx + side, fy + 4, 0, timber_g, 0)
		c.put_g(sx + side, fy + 5, 0, timber_g, 0)
		c.put_g(sx + side * 2, fy + 5, 0, timber_g, 0)
		c.put_g(sx + side * 2, fy + 6, 0, timber_g, 0)
		c.put_g(sx + side * 2, fy + 7, 0, timber_g, 0)
		c.put_g(sx + side, fy + 7, 0, timber_g, 0)
	c.anchors[&"shrine"] = c.lp(0, 14, 3)
	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"carved_post")


# ===================================================================== 4. charcoal_clamp

## Domed earth-and-turf charcoal burner's mound with stacked billets, glowing draft vents, and smoke hole.
static func charcoal_clamp(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var rad: int = int(opts.get("radius", 15))
	var hgt: int = int(opts.get("height", 19))
	var dirt_g := c.grp(&"dirt", [&"dirt", &"soil", &"ddirt"])
	var turf_g := c.grp(&"turf", [&"deepmoss", &"moss", &"grass", &"turf", &"dirt"])
	var char_g := c.grp(&"char", [&"char", &"dark", &"dstone"])
	var ash_g := c.grp(&"ash", [&"ash", &"stone", &"ashlar"])
	var wood_g := c.grp(&"bark", [&"bark", &"oak", &"oldbark", &"wood"])
	var ember_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var stone_g := c.grp(&"stone", [&"cobble", &"stone", &"dstone"])

	# Grounded base + domed earth mound with central smoke flue and 4 low stone draft vents
	for y in range(-2, hgt + 1):
		var t := clampf(float(y) / float(hgt), 0.0, 1.0)
		var r_cur := float(rad) * sqrt(maxf(0.0, 1.0 - t * t * 0.88))
		for lz in range(-rad - 2, rad + 3):
			for lx in range(-rad - 2, rad + 3):
				var d := Vector2(lx, lz).length()
				var n := (VoxelVolume.hash3(lx + c.seed_val, y, lz) - 0.5) * 1.1
				if y < 0:
					if d <= float(rad) + 1.0:
						c.put_g(lx, y, lz, dirt_g)
					continue
				# Central smoke chimney cavity at top (y >= hgt - 5, d < 2.2)
				if y >= hgt - 5 and d < 2.2:
					if y == hgt - 5:
						c.put_g(lx, y, lz, ember_g, 0)
					continue
				if d <= r_cur:
					# Low vent holes at the 4 cardinal points (y = 1..2)
					var on_vent := (y == 1 or y == 2) and ((absi(lx) <= 1 and absi(lz) >= rad - 3) or (absi(lz) <= 1 and absi(lx) >= rad - 3))
					if on_vent:
						if d < r_cur - 1.5:
							c.put_g(lx, y, lz, ember_g, 0)
						continue
					var outer := d >= r_cur - 2.0
					if y >= hgt - 3 and d <= 4.2:
						c.put_g(lx, y, lz, ash_g if VoxelVolume.hash3(lx, y, lz) > 0.45 else char_g)
					elif outer:
						var hv := VoxelVolume.value_noise((lx + c.seed_val) * 0.25, (lz + y) * 0.25, 17)
						if y >= hgt - 6 and hv > 0.55:
							c.put_g(lx, y, lz, char_g)
						elif y <= 4 and hv < 0.35:
							c.put_g(lx, y, lz, wood_g)  # stacked billet ends peeking under earth
						elif hv > 0.62:
							c.put_g(lx, y, lz, turf_g)
						else:
							c.put_g(lx, y, lz, dirt_g)
					else:
						c.put_g(lx, y, lz, char_g if y < hgt / 2 else wood_g)
	# Ring of retaining stones & wooden hurdle stakes around the base (strictly grounded y = -1..6)
	for k in 12:
		var ang := k * TAU / 12.0
		var sx := roundi(cos(ang) * float(rad))
		var sz := roundi(sin(ang) * float(rad))
		for y in range(-1, 7 if k % 2 == 0 else 4):
			c.put_g(sx, y, sz, wood_g if k % 2 == 0 else stone_g)
	c.anchors[&"smoke"] = c.lp(0, hgt + 1, 0)
	c.anchors[&"hearth"] = c.lp(0, hgt - 4, 0)
	c.use_points.append(c.lp(0, 0, rad + 6))
	return c.result(&"charcoal_clamp")


# ===================================================================== 5. headframe

## Tall A-frame mine shaft timber hoist gallows with cribbed shaft collar, crown sheave wheel, cable, and windlass.
static func headframe(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var hgt: int = int(opts.get("height", 56))
	var timber_g := c.grp(&"timber", [&"dtimber", &"oak", &"pinebark", &"wood"])
	var plank_g := c.grp(&"plank", [&"dplank", &"plank", &"wood"])
	var stone_g := c.grp(&"stone", [&"dstone", &"granite", &"ashlar", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])
	var dark_g := c.grp(&"dark", [&"dark", &"drock"])

	# Grounded stone & cribbed timber shaft collar (lx = -11..11, lz = -11..11, y = -3..1)
	# Shallow recessed sump floor at y = -3 (<= 3 vox step-up from deck y = 0 so nobody gets pit-trapped!).
	for y in range(-3, 2):
		for lz in range(-11, 12):
			for lx in range(-11, 12):
				var in_shaft := absi(lx) <= 6 and absi(lz) <= 6
				if in_shaft:
					if y == -3:
						c.put_g(lx, y, lz, dark_g, 0)  # dark shaft deck bottom (solid collision, walkable escape!)
					else:
						c.clear(lx, y, lz)
				elif absi(lx) <= 8 and absi(lz) <= 8:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.timber(p, false, timber_g))
				elif y <= 0:
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, stone_g))
	# Safety guard rails around left, right, back, AND low front safety stop-curb (y = 2) on loading side!
	for sx: int in [-9, 9]:
		for sz: int in [-9, 9]:
			c.box_t(Vector3i(sx, 1, sz), Vector3i(sx + (1 if sx < 0 else -1), 13, sz + (1 if sz < 0 else -1)), true, timber_g)
	for ry: int in [7, 12]:
		c.box_t(Vector3i(-9, ry, -9), Vector3i(9, ry, -9), false, plank_g)
		c.box_t(Vector3i(-9, ry, -9), Vector3i(-9, ry, 9), false, plank_g)
		c.box_t(Vector3i(9, ry, -9), Vector3i(9, ry, 9), false, plank_g)
	# Front safety bumper rail along shaft collar edge (lx = -8..-4 and +4..+8 at lz = 8, y = 2..7)
	c.box_t(Vector3i(-8, 2, 8), Vector3i(-4, 7, 8), false, timber_g)
	c.box_t(Vector3i(4, 2, 8), Vector3i(8, 7, 8), false, timber_g)
	c.box_t(Vector3i(-8, 2, 8), Vector3i(8, 2, 8), false, timber_g)
	# Four battered heavy timber A-frame legs (from corners +-10 at y=0 tapering smoothly to +-5 at y=hgt-8)
	# Using 6-connected line6 with thick=1 so legs are sturdy 3x3 timbers with ZERO floating gaps!
	var top_y := hgt - 8
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			c.line6(Vector3i(sx * 10, 0, sz * 10), Vector3i(sx * 5, top_y, sz * 4), timber_g, -1, 1)
	# Horizontal tie beams & diagonal X-braces at mid height (STYLE_RULES R2.4)
	var mid_y := top_y / 2
	var mx := 7
	var mz := 7
	c.box_t(Vector3i(-mx, mid_y, -mz), Vector3i(mx, mid_y + 1, -mz), false, timber_g)
	c.box_t(Vector3i(-mx, mid_y, mz), Vector3i(mx, mid_y + 1, mz), false, timber_g)
	c.box_t(Vector3i(-mx, mid_y, -mz), Vector3i(-mx, mid_y + 1, mz), false, timber_g)
	c.box_t(Vector3i(mx, mid_y, -mz), Vector3i(mx, mid_y + 1, mz), false, timber_g)
	c.line6(Vector3i(-mx, mid_y, -mz), Vector3i(mx, top_y - 2, -mz + 2), timber_g, -1, 0)
	c.line6(Vector3i(mx, mid_y, -mz), Vector3i(-mx, top_y - 2, -mz + 2), timber_g, -1, 0)
	# Crown deck beams (y = top_y..top_y+2)
	c.box_t(Vector3i(-7, top_y, -6), Vector3i(7, top_y + 2, -4), false, timber_g)
	c.box_t(Vector3i(-7, top_y, 4), Vector3i(7, top_y + 2, 6), false, timber_g)
	c.box_t(Vector3i(-6, top_y, -6), Vector3i(-4, top_y + 2, 6), false, timber_g)
	c.box_t(Vector3i(4, top_y, -6), Vector3i(6, top_y + 2, 6), false, timber_g)
	# Sheave wheel bearing blocks & iron axle running along X at (0, top_y+5, 0)
	c.box_t(Vector3i(-5, top_y + 3, -2), Vector3i(-4, top_y + 6, 2), true, timber_g)
	c.box_t(Vector3i(4, top_y + 3, -2), Vector3i(5, top_y + 6, 2), true, timber_g)
	c.box_g(Vector3i(-5, top_y + 5, 0), Vector3i(5, top_y + 5, 0), iron_g, 0)
	# Spoked iron-rimmed hoist sheave wheel in YZ plane (radius 7)
	var wy := top_y + 5
	var wr := 7
	for dy in range(-wr, wr + 1):
		for dz in range(-wr, wr + 1):
			var d := Vector2(dy, dz).length()
			if d <= float(wr) + 0.35 and d >= float(wr) - 1.55:
				for lx: int in [-1, 0, 1]:
					c.put_g(lx, wy + dy, dz, iron_g if absi(lx) == 1 else timber_g, 0)
			elif d < float(wr) - 1.4 and (absi(dy) <= 1 or absi(dz) <= 1 or absi(absi(dy) - absi(dz)) <= 1):
				c.put_g(0, wy + dy, dz, timber_g, 1)
	# Vertical hoist rope descending straight from wheel rim down into shaft & ore bucket (6-connected)
	for y in range(-2, wy + 1):
		c.put_g(0, y, 0, rope_g, y % 2)
	# Suspended iron-banded ore bucket resting near shaft bottom (y = -2..4)
	for y in range(-2, 5):
		for lz in range(-2, 3):
			for lx in range(-2, 3):
				var rim := absi(lx) == 2 or absi(lz) == 2
				if y == -2 or rim:
					c.put_g(lx, y, lz, iron_g if (y == 0 or y == 4) else plank_g, 0)
	# Front hand-cranked windlass drum mounted on front posts (lz = 9..10, y = 13..15)
	c.box_t(Vector3i(-9, 13, 9), Vector3i(9, 15, 10), false, plank_g)
	for lx in range(-4, 5):
		c.put_g(lx, 16, 9, rope_g, 0)
		c.put_g(lx, 14, 11, rope_g, 1)
	# Iron crank handle on right post
	c.box_g(Vector3i(10, 14, 9), Vector3i(11, 14, 9), iron_g, 1)
	c.box_g(Vector3i(11, 14, 9), Vector3i(11, 18, 9), iron_g, 1)
	c.box_g(Vector3i(11, 18, 9), Vector3i(13, 18, 9), plank_g, 0)
	# Rope from windlass drum rising cleanly up to the front wheel rim
	c.line6(Vector3i(0, 15, 9), Vector3i(0, wy, wr - 1), rope_g, 0, 0)
	c.use_points.append(c.lp(0, 0, 15))
	return c.result(&"headframe")


# ===================================================================== 6. market_cross

## Stepped octagonal stone market cross centerpiece (footprint 28x28, height 56..62 vox).
## Steps rise 3 vox each with 3-vox goings (walkable). Underdeep variant uses dark stone + glowing fungus brazier.
static func market_cross(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var stone_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone", &"stone"])
	var coping_g := c.grp(&"coping", [&"ashlar", &"granite", &"cstone", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var glow_g := c.grp(&"glow", [&"lamp", &"fungus", &"ember"])
	var is_underdeep: bool = bool(opts.get("underdeep", false))

	# 3 stepped octagonal ashlar tiers (y = -2..8: steps of 3 vox rise)
	var tiers := [[14, -2, 2], [10, 3, 5], [7, 6, 8]]
	for t: Array in tiers:
		var rr: int = t[0]
		var y0: int = t[1]
		var y1: int = t[2]
		for y in range(y0, y1 + 1):
			for lz in range(-rr, rr + 1):
				for lx in range(-rr, rr + 1):
					if absi(lx) + absi(lz) > rr + rr * 2 / 3:
						continue
					var p := c.lp(lx, y, lz)
					var top_edge := y == y1 and (absi(lx) == rr or absi(lz) == rr)
					c.put_w(p, c.shade(coping_g, 3 if float(pal.groups[coping_g].size()) > 3 else 0) if top_edge else c.stone(p, stone_g))
	# Moulded pedestal plinth (y = 9..19, 7x7 chamfered)
	for y in range(9, 20):
		var hw := 4 if (y <= 10 or y >= 18) else 3
		for lz in range(-hw, hw + 1):
			for lx in range(-hw, hw + 1):
				if absi(lx) == hw and absi(lz) == hw and y > 10 and y < 18:
					continue
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, stone_g))
	# Tall chamfered shaft (y = 20..46, 5x5 chamfered to 3x3 upper)
	for y in range(20, 47):
		var hw := 2 if y < 34 else 1
		for lz in range(-hw, hw + 1):
			for lx in range(-hw, hw + 1):
				if hw == 2 and absi(lx) == 2 and absi(lz) == 2:
					continue
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, stone_g))
	# Carved capital collar (y = 47..49, 5x5)
	for y in range(47, 50):
		var hw := 3 if y == 49 else 2
		for lz in range(-hw, hw + 1):
			for lx in range(-hw, hw + 1):
				if absi(lx) == 3 and absi(lz) == 3:
					continue
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, coping_g))
	if is_underdeep:
		# Subterranean loot-market variant: glowing iron-caged fungus brazier atop the obelisk!
		for y in range(50, 56):
			for lz in range(-2, 3):
				for lx in range(-2, 3):
					var corner := absi(lx) == 2 and absi(lz) == 2
					if y == 50 or y == 55:
						c.put_g(lx, y, lz, iron_g, 0)
					elif corner:
						c.put_g(lx, y, lz, iron_g, 1)
					elif absi(lx) <= 1 and absi(lz) <= 1:
						c.put_g(lx, y, lz, glow_g, 0)
		c.anchors[&"lamp"] = c.lp(0, 53, 0)
	else:
		# Classic stepped medieval cross finial (y = 50..60) + twin iron lantern brackets at y = 36
		for y in range(50, 61):
			c.put_g(0, y, 0, coping_g, 0)
			c.put_g(0, y, -1, coping_g, 1)
		for lx in range(-4, 5):
			for y in range(55, 57):
				c.put_g(lx, y, 0, coping_g, 0)
				c.put_g(lx, y, -1, coping_g, 1)
		# Lantern bracket projecting front (+z) at y = 38
		for lz in range(2, 6):
			c.put_g(0, 38, lz, iron_g, 0)
		c.put_g(0, 37, 2, iron_g, 0)
		c.put_g(0, 37, 3, iron_g, 0)
		for y in range(33, 38):
			for lz in range(4, 7):
				for lx in range(-1, 2):
					var cap := y == 33 or y == 37
					var frame := absi(lx) == 1 and (lz == 4 or lz == 6)
					if cap or frame:
						c.put_g(lx, y, lz, iron_g, 1 if cap else 0)
					elif lx == 0 and lz == 5:
						c.put_g(lx, y, lz, glow_g, 0)
		c.anchors[&"lamp"] = c.lp(0, 35, 5)
	c.use_points.append(c.lp(0, 0, 18))
	return c.result(&"market_cross")


# ===================================================================== 7. price_board

## Standing timber economy price board (P3 surface): hooded twin posts, dark board, colored goods pips & chalk price bars.
static func price_board(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var roof_g := c.grp(&"roof", [&"shingle", &"slate", &"straw", &"dplank"])
	var stone_g := c.grp(&"stone", [&"ashlar", &"stone", &"dstone"])
	var dark_g := c.grp(&"dark", [&"dark", &"slate", &"dstone"])
	var chalk_g := c.grp(&"chalk", [&"linen", &"whitewash", &"canvas"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"fungus"])

	# Grounded stone footings & twin heavy posts (lx = -11..-10 and 10..11, y = -2..36 for H4 >= 32 hood clearance!)
	for sx: int in [-11, 10]:
		for y in range(-2, 3):
			for lz in range(-2, 3):
				for lx in range(sx - 1, sx + 3):
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, stone_g))
		c.box_t(Vector3i(sx, 2, -1), Vector3i(sx + 1, 39, 1), true, timber_g)
		# Front/back stabilizing foot-braces (grounded to footing!)
		c.line6(Vector3i(sx, 2, 3), Vector3i(sx, 7, 1), timber_g, -1, 0)
		c.line6(Vector3i(sx, 2, -3), Vector3i(sx, 7, -1), timber_g, -1, 0)
	# Framed backboard at human eye level (lx = -10..10, y = 13..28, lz = -1..0)
	c.box_t(Vector3i(-10, 12, -1), Vector3i(10, 13, 1), false, timber_g)   # bottom sill
	c.box_t(Vector3i(-10, 28, -1), Vector3i(10, 29, 1), false, timber_g)   # top rail
	for y in range(14, 28):
		for lx in range(-9, 10):
			c.put_g(lx, y, -1, plank_g, 1)
			c.put_g(lx, y, 0, dark_g, 0)  # dark chalk slate face
	# 4 rows of goods icon pips + deterministic chalk price bars on face
	var goods_colors := [
		c.grp(&"grain_col", [&"straw", &"ochre", &"hay"]),
		c.grp(&"food_col", [&"rpaint", &"brick", &"paint"]),
		c.grp(&"timber_col", [&"plank", &"wood"]),
		c.grp(&"iron_col", [&"bluewash", &"slate", &"iron"]),
	]
	var prices: Dictionary = opts.get("prices", {})
	var keys := ["grain", "meat_fish", "timber", "iron"]
	for row in 4:
		var ry := 25 - row * 3
		var gc: StringName = goods_colors[row]
		# Goods icon (2x2 pip on left)
		c.put_g(-8, ry, 0, gc, 0)
		c.put_g(-7, ry, 0, gc, 0)
		c.put_g(-8, ry - 1, 0, gc, 0)
		c.put_g(-7, ry - 1, 0, gc, 0)
		# Chalk bar length reflects price ratio (2..8 vox)
		var pr: float = float(prices.get(keys[row], 0.6 + VoxelVolume.hash3(c.seed_val, row, 71) * 1.4))
		var bar_len := clampi(roundi(pr * 4.5), 2, 8)
		for bx in range(-5, -5 + bar_len):
			c.put_g(bx, ry, 0, chalk_g, 0)
	# Pinned parchment notice on right side of board (lx = 4..8, y = 16..24) + red wax seal!
	for y in range(16, 25):
		for lx in range(4, 9):
			c.put_g(lx, y, 1, chalk_g, 0 if y % 2 == 0 else 1)
	c.put_g(6, 23, 1, c.grp(&"seal", [&"rpaint", &"paint", &"brick"]), 0)
	# Pitched weather hood roof (y = 35..40, lz = -4..4) cleanly above H4 = 32!
	for lz in range(-4, 5):
		var lift := 3 - absi(lz)
		for lx in range(-13, 14):
			for t in 2:
				c.put_g(lx, 37 + lift - t, lz, roof_g, 0 if t == 0 else 1)
	# Hanging lantern mounted strictly to roof UNDERSIDE (y = 35 touches roof y = 36, never penetrates top y = 37; bottom y = 32 >= H4!)
	c.put_g(0, 35, 3, iron_g, 1)
	c.put_g(0, 34, 3, lamp_g, 0)
	c.put_g(0, 33, 3, lamp_g, 0)
	c.put_g(0, 32, 3, iron_g, 1)
	c.anchors[&"price_board"] = c.lp(0, 19, 1)
	c.anchors[&"lamp"] = c.lp(0, 34, 3)
	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"price_board")


# ===================================================================== 8. millstones

## Paired horizontal grinding millstones in a timber hurst frame + tun casing, grain hopper, and flour sack.
static func millstones(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var stone_g := c.grp(&"stone", [&"granite", &"ashlar", &"stone", &"dstone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var flour_g := c.grp(&"flour", [&"whitewash", &"linen", &"canvas"])
	var grain_g := c.grp(&"grain", [&"straw", &"hay", &"ochre"])
	var sack_g := c.grp(&"canvas", [&"canvas", &"linen"])

	# Grounded heavy timber hurst platform (lx = -9..9, lz = -9..9, y = -1..7)
	for sx: int in [-9, 7]:
		for sz: int in [-9, 7]:
			c.box_t(Vector3i(sx, -1, sz), Vector3i(sx + 2, 7, sz + 2), true, timber_g)
	c.box_t(Vector3i(-9, 6, -9), Vector3i(9, 7, 9), false, plank_g)
	c.box_t(Vector3i(-9, 3, -9), Vector3i(9, 4, -8), false, timber_g)
	c.box_t(Vector3i(-9, 3, 8), Vector3i(9, 4, 9), false, timber_g)
	# Under-hurst vertical timber drive shaft & iron gear wheel (y = 0..7)
	c.box_t(Vector3i(-1, 0, -1), Vector3i(1, 7, 1), true, timber_g)
	for lz in range(-4, 5):
		for lx in range(-4, 5):
			if Vector2(lx, lz).length() <= 4.3:
				c.put_g(lx, 3, lz, iron_g if absi(lx) + absi(lz) > 4 else timber_g, 0)
	# Paired circular millstones: bedstone (y = 8..10) + runner stone (y = 11..14)
	for y in range(8, 15):
		for lz in range(-8, 9):
			for lx in range(-8, 9):
				var d := Vector2(lx, lz).length()
				if d <= 7.8:
					if d < 1.8 and y >= 11:
						c.put_g(lx, y, lz, iron_g, 0)  # central eye & rynd
					elif y == 11 and d > 7.0:
						c.put_g(lx, y, lz, c.grp(&"dark", [&"dark", &"mortar"]), 0)  # seam between stones
					else:
						var furrow := posmod(lx + lz, 4) == 0 and y == 14
						c.put_g(lx, y, lz, stone_g, 0 if furrow else (1 if y >= 12 else 2))
	# Partial slatted wooden meal tun hoop wrapping the back half (lz <= 1, y = 8..15)
	for y in range(8, 16):
		for lz in range(-9, 2):
			for lx in range(-9, 10):
				var d := Vector2(lx, lz).length()
				if d >= 7.8 and d <= 9.2:
					c.put_g(lx, y, lz, iron_g if (y == 10 or y == 14) else plank_g, 0)
	# Meal chute projecting forward (+z) pouring flour into a waiting sack on the floor!
	for lz in range(7, 11):
		c.put_g(-1, 8 - (lz - 7) / 2, lz, plank_g, 1)
		c.put_g(1, 8 - (lz - 7) / 2, lz, plank_g, 1)
		c.put_g(0, 8 - (lz - 7) / 2, lz, flour_g, 0)
	# Grounded flour sack under chute (lz = 10..13, y = 0..6)
	for y in range(0, 7):
		for lz in range(9, 14):
			for lx in range(-2, 3):
				if Vector2(lx, lz - 11).length() <= 2.3:
					c.put_g(lx, y, lz, flour_g if y == 6 else sack_g, 0)
	# Wooden hopper gallows frame (y = 8..24) & pyramidal grain hopper above runner stone (y = 17..24)
	c.box_t(Vector3i(-8, 8, -2), Vector3i(-7, 23, 0), true, timber_g)
	c.box_t(Vector3i(7, 8, -2), Vector3i(8, 23, 0), true, timber_g)
	c.box_t(Vector3i(-8, 22, -2), Vector3i(8, 23, 0), false, timber_g)
	for y in range(16, 25):
		var hw := 1 + (y - 16) / 2
		for lz in range(-hw, hw + 1):
			for lx in range(-hw, hw + 1):
				var wall := absi(lx) >= hw - 1 or absi(lz) >= hw - 1
				if wall:
					c.put_g(lx, y, lz, plank_g, 0 if y % 2 == 0 else 1)
				elif y == 23:
					c.put_g(lx, y, lz, grain_g)  # golden grain fill!
	# Iron spindle connecting hopper to runner stone
	for y in range(15, 23):
		c.put_g(0, y, 0, iron_g, 0)
	c.use_points.append(c.lp(0, 0, 17))
	return c.result(&"millstones")


# ===================================================================== 9. waterwheel

## Large spoked timber waterwheel (radius 20..24, width 8) on a heavy oak axle resting on a grounded stone pier.
## `facing` points outward from the mill wall along the axle (+Z local = away from mill wall; wheel rotates in XY!).
static func waterwheel(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var rad: int = int(opts.get("radius", 20))
	var wdt: int = int(opts.get("width", 8))
	var overshot: bool = bool(opts.get("overshot", false))
	var standalone: bool = bool(opts.get("standalone", false))
	var timber_g := c.grp(&"timber", [&"doak", &"oak", &"pinebark", &"dtimber"])
	var plank_g := c.grp(&"plank", [&"plank", &"wood", &"dplank"])
	var stone_g := c.grp(&"stone", [&"ashlar", &"granite", &"cobble", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var water_g := c.grp(&"water", [&"dwater", &"bluewash", &"tunic"])

	var cy := rad - 2  # axle height above floor/waterline (lower paddles dip cleanly to y = -2)
	# Recessed open stone-lined mill-race trough beneath the wheel: stone bed y=-5..-4, open water y=-3..-2, AIR y=-1..+1!
	for lz in range(0, wdt + 5):
		for lx in range(-rad - 4, rad + 5):
			var wall := lz == 0 or lz == wdt + 4 or absi(lx) == rad + 4
			for y in range(-5, 2):
				var p := c.lp(lx, y, lz)
				if wall or y <= -4:
					c.put_w(p, c.stone(p, stone_g))
				elif y <= -2:
					c.put_g(lx, y, lz, water_g)
				else:
					c.clear(lx, y, lz)  # clear ground surface y=-1..+1 so water mill-race is genuinely open!
	# Grounded outer stone pillow-block bearing pier at lz = wdt + 2..wdt + 5 (y = -5..cy+1)
	for y in range(-5, cy + 2):
		var hw := 4 if y < 6 else 3
		for lz in range(wdt + 1, wdt + 5):
			for lx in range(-hw, hw + 1):
				var p := c.lp(lx, y, lz)
				c.put_w(p, c.stone(p, stone_g))
	# If standalone (for op showcase), add inner bearing pier too so axle is grounded at both ends
	if standalone:
		for y in range(-5, cy + 2):
			var hw := 4 if y < 6 else 3
			for lz in range(-3, 1):
				for lx in range(-hw, hw + 1):
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, stone_g))
	# Heavy 4x4 horizontal oak axle beam spanning lz = -2..wdt + 3 at y = cy-1..cy+2
	c.box_t(Vector3i(-1, cy - 1, -2), Vector3i(2, cy + 2, wdt + 3), false, timber_g)
	# Iron hub bands around axle inside wheel (lz = 1..wdt)
	for lz in range(1, wdt + 1):
		for dy in range(-3, 5):
			for dx in range(-3, 5):
				if Vector2(dx - 0.5, dy - 0.5).length() <= 3.8:
					var is_band := lz == 1 or lz == wdt
					c.put_g(dx, cy + dy, lz, iron_g if is_band else timber_g, 0)
	# Twin circular wooden rims (lz = 1..2 and lz = wdt-1..wdt) + 8 sturdy 6-connected spokes
	var r_in := float(rad - 5)
	var r_out := float(rad - 1)
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d := Vector2(dx, dy).length()
			if d >= r_in and d <= r_out:
				for lz: int in [1, 2, wdt - 1, wdt]:
					var iron_tire := d >= r_out - 0.9 and (lz == 1 or lz == wdt)
					c.put_g(dx, cy + dy, lz, iron_g if iron_tire else timber_g, 0 if iron_tire else -1)
	# 8 radial spokes (strictly 6-connected via line6!)
	for k in 8:
		var ang := k * TAU / 8.0
		var ex := roundi(cos(ang) * float(rad - 3))
		var ey := cy + roundi(sin(ang) * float(rad - 3))
		c.line6(Vector3i(0, cy, 2), Vector3i(ex, ey, 2), timber_g, -1, 0)
		c.line6(Vector3i(0, cy, wdt - 1), Vector3i(ex, ey, wdt - 1), timber_g, -1, 0)
	# 16 timber paddles / buckets spanning between the two rims (lz = 2..wdt-1), strictly 6-connected
	for k in 16:
		var ang := k * TAU / 16.0
		var ca := cos(ang)
		var sa := sin(ang)
		var p0 := Vector3i(roundi(ca * float(rad - 5)), cy + roundi(sa * float(rad - 5)), 2)
		var p1 := Vector3i(roundi(ca * float(rad + 1)), cy + roundi(sa * float(rad + 1)), 2)
		for lz in range(2, wdt):
			var wet := p1.y < 5
			c.line6(Vector3i(p0.x, p0.y, lz), Vector3i(p1.x, p1.y, lz), timber_g if wet else plank_g, 2 if wet else 1, 0)
	# Optional overshot launder timber flume above the wheel (pine_upland / slope mills!)
	if overshot:
		var fy := cy + rad + 2
		# Grounded trestle posts supporting the flume at lx = -rad-2
		c.box_t(Vector3i(-rad - 3, -2, 1), Vector3i(-rad - 2, fy + 2, 2), true, timber_g)
		c.box_t(Vector3i(-rad - 3, -2, wdt - 1), Vector3i(-rad - 2, fy + 2, wdt), true, timber_g)
		for lx in range(-rad - 4, 3):
			for lz in range(1, wdt + 1):
				var side := lz == 1 or lz == wdt
				c.put_g(lx, fy, lz, plank_g, 1)
				if side:
					c.put_g(lx, fy + 1, lz, plank_g, 0)
					c.put_g(lx, fy + 2, lz, plank_g, 0)
				else:
					c.put_g(lx, fy + 1, lz, water_g)
	c.use_points.append(c.lp(0, 0, wdt + 8))
	return c.result(&"waterwheel")


# ===================================================================== 10. net_rack

## Timber A-frame fishing net drying rack with woven 6-connected net curtain, dried fish, and rope floats.
static func net_rack(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var half_w: int = int(opts.get("half_w", 10))
	var hgt: int = int(opts.get("height", 24))
	var timber_g := c.grp(&"timber", [&"goak", &"oak", &"wood"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])
	var fish_g := c.grp(&"fish", [&"fish", &"slate", &"stone"])
	var plank_g := c.grp(&"plank", [&"plank", &"wood"])

	# Grounded twin A-frame timber supports at lx = -half_w and +half_w
	for sx: int in [-half_w, half_w]:
		c.box_t(Vector3i(sx, -2, -1), Vector3i(sx + (1 if sx < 0 else -1), hgt, 0), true, timber_g)
		# Front & back diagonal leg struts (6-connected from grounded base y=-1 up into post at y=10)
		c.line6(Vector3i(sx, -1, 4), Vector3i(sx, 10, 0), timber_g, -1, 0)
		c.line6(Vector3i(sx, -1, -5), Vector3i(sx, 10, -1), timber_g, -1, 0)
	# Top ridge pole (y = hgt-1..hgt) and mid drying bar (y = 11)
	c.box_t(Vector3i(-half_w - 2, hgt - 1, -1), Vector3i(half_w + 2, hgt, 0), false, timber_g)
	c.box_t(Vector3i(-half_w, 11, 0), Vector3i(half_w, 11, 0), false, plank_g)
	# Draped woven net mesh: vertical ropes every 3 vox + horizontal cross-cords every 3 vox -> 100% 6-connected!
	for y in range(4, hgt - 1):
		var sag := 1 if (y < 14 and y > 6) else 0
		for lx in range(-half_w + 2, half_w - 1):
			var vert := posmod(lx + half_w, 3) == 0
			var horiz := posmod(y, 3) == 0
			if vert or horiz:
				# Gentle billow: net drapes on both sides of ridge (lz = 0 and lz = -1 near top)
				c.put_g(lx, y, 0, rope_g, 0 if vert else 1)
				if y >= hgt - 5 and vert:
					c.put_g(lx, y, -1, rope_g, 1)
				if sag == 1 and vert and y == 10:
					c.put_g(lx, y, 1, plank_g, 0)  # wooden cork net floats!
	# Hanging dried silver fish from mid drying bar (y = 6..10, lz = 1)
	for lx in range(-half_w + 4, half_w - 3, 4):
		c.put_g(lx, 11, 1, rope_g, 0)
		for k in range(1, 6):
			c.put_g(lx, 11 - k, 1, fish_g, 0 if k % 2 == 0 else 1)
	# Grounded fish basket / coiled rope at base (lx = -half_w+3..-half_w+6, y = 0..3)
	for y in range(0, 4):
		for lz in range(-1, 3):
			for lx in range(-half_w + 3, -half_w + 7):
				c.put_g(lx, y, lz, rope_g if y == 3 else plank_g, 0)
	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"net_rack")


# ===================================================================== 11. saw_frame

## Timber sawpit / sash-saw frame with trestle skids, half-cut log, vertical gantry, iron rip-saw blade, and sawdust pile.
static func saw_frame(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var timber_g := c.grp(&"timber", [&"oak", &"pinebark", &"dtimber", &"wood"])
	var plank_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var bark_g := c.grp(&"bark", [&"bark", &"pinebark", &"oldbark"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var dust_g := c.grp(&"sawdust", [&"straw", &"sand", &"ochre"])

	# Grounded trestle frame (lx = -13..13, lz = -6..6, deck top y = 11)
	for sx: int in [-12, -2, 2, 11]:
		for sz: int in [-6, 5]:
			c.box_t(Vector3i(sx, -2, sz), Vector3i(sx + 1, 11, sz + 1), true, timber_g)
	# Twin longitudinal bearer skids + cross-ties
	c.box_t(Vector3i(-13, 10, -6), Vector3i(13, 11, -5), false, timber_g)
	c.box_t(Vector3i(-13, 10, 5), Vector3i(13, 11, 6), false, timber_g)
	for sx: int in [-12, -4, 4, 11]:
		c.box_t(Vector3i(sx, 9, -5), Vector3i(sx + 1, 10, 5), false, plank_g)
	# Open-front twin-portal sash-saw gantry straddling in X (lx = -5..-4 and +4..+5) so the central iron
	# rip-saw blade and split log kerf at lx = 0 are 100% unobstructed from front and 3/4 views!
	for sx: int in [-5, 4]:
		c.box_t(Vector3i(sx, -2, -7), Vector3i(sx + 1, 29, -6), true, timber_g)
		c.box_t(Vector3i(sx, -2, 6), Vector3i(sx + 1, 29, 7), true, timber_g)
		c.box_t(Vector3i(sx, 28, -7), Vector3i(sx + 1, 29, 7), false, timber_g)
		# Overhead knee braces (strictly grounded into posts)
		c.line6(Vector3i(sx, 23, -5), Vector3i(sx, 27, -2), timber_g, -1, 0)
		c.line6(Vector3i(sx, 23, 5), Vector3i(sx, 27, 2), timber_g, -1, 0)
	# Overhead longitudinal tie beams & central saw-head carrier beam (y = 28..29)
	c.box_t(Vector3i(-5, 28, -7), Vector3i(5, 29, -6), false, timber_g)
	c.box_t(Vector3i(-5, 28, 6), Vector3i(5, 29, 7), false, timber_g)
	c.box_t(Vector3i(-5, 28, -1), Vector3i(5, 29, 1), false, timber_g)
	# Timber log resting on trestle (lx = -12..12, radius 3.5 centered at y=14, lz=0), split cleanly on right side!
	for lx in range(-12, 13):
		for dy in range(-3, 4):
			for dz in range(-3, 4):
				var d := Vector2(dy, dz).length()
				if d > 3.5:
					continue
				# Visible saw kerf split on the sawn half (lx >= 0, dz == 0)
				if lx >= 0 and dz == 0:
					continue
				var outer := d > 2.4
				var cut_face := lx > 0 and absi(dz) == 1
				var end_cut := absi(lx) == 12
				if cut_face or end_cut:
					c.put_g(lx, 14 + dy, dz, plank_g, 0 if (dy + lx) % 2 == 0 else 1)
				else:
					c.put_g(lx, 14 + dy, dz, bark_g if outer else plank_g)
	# Back-guided reciprocating saw sash (vertical guide stiles on BACK at lz = -5 so ZERO front occlusion!)
	c.box_t(Vector3i(-3, 24, -5), Vector3i(3, 25, -4), false, plank_g)  # upper rear cross-bar
	c.box_t(Vector3i(-3, 5, -5), Vector3i(3, 6, -4), false, plank_g)    # lower rear cross-bar
	c.box_t(Vector3i(-3, 6, -5), Vector3i(-3, 24, -5), true, plank_g)   # rear left stile
	c.box_t(Vector3i(3, 6, -5), Vector3i(3, 24, -5), true, plank_g)     # rear right stile
	# Cantilevered blade arms reaching from rear sash to blade plane lz = 0 (strictly 6-connected!)
	c.box_t(Vector3i(-1, 24, -5), Vector3i(1, 25, 1), false, plank_g)   # upper blade clamp arm
	c.box_t(Vector3i(-1, 5, -5), Vector3i(1, 6, 1), false, plank_g)     # lower blade clamp arm
	# Iron suspension rods connecting upper blade arm up to overhead gantry crossbeam
	c.box_g(Vector3i(0, 26, 0), Vector3i(0, 27, 0), iron_g, 0)
	c.box_g(Vector3i(-3, 26, -5), Vector3i(-3, 27, -5), iron_g, 0)
	c.box_g(Vector3i(3, 26, -5), Vector3i(3, 27, -5), iron_g, 0)
	c.box_t(Vector3i(-3, 28, -5), Vector3i(3, 28, -5), false, timber_g)
	# Broad gleaming 2-vox iron rip-saw blade biting visibly into the open log kerf at lx = 0..1, lz = 0!
	for y in range(7, 24):
		c.put_g(0, y, 0, iron_g, 1)
		c.put_g(1, y, 0, iron_g, 0 if y % 2 == 0 else 1)
		if y % 2 == 0 and y >= 9 and y <= 21:
			c.put_g(-1, y, 0, iron_g, 1)  # gleaming saw teeth biting into uncut log!
	# Mounded sawdust pile on floor directly under the cut (y = 0..4)
	for y in range(0, 5):
		var rr := 5.0 - float(y) * 1.1
		for lz in range(-5, 6):
			for lx in range(-5, 6):
				if Vector2(lx, lz).length() <= rr:
					c.put_g(lx, y, lz, dust_g)
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"saw_frame")


# ===================================================================== 12. stone_arch_bridge

## Human-scale walkable stone arch bridge with voussoir arch ring, cobblestone roadway, parapets, and water bed.
## Spans along `facing` (lz = -half_span..+half_span), roadway width lx = -half_w..+half_w.
## Strictly obeys SCALE.md G1: deck rises <= 1 vox per 3 vox run (zero jumps needed!).
static func stone_arch_bridge(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var half_span: int = int(opts.get("half_span", 34))     # total bridge span 69 vox (~4.3 m)
	var half_w: int = int(opts.get("half_w", 14))           # total width 29 vox -> 23-vox clear roadway!
	var arch_r: float = float(opts.get("arch_radius", 14.0))
	var crown_h: int = int(opts.get("crown_rise", 7))       # gentle 7-vox arch crown over 34-vox half-span
	var stone_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone", &"stone"])
	var cobble_g := c.grp(&"cobble", [&"cobble", &"dflag", &"pebble", &"stone"])
	var coping_g := c.grp(&"coping", [&"ashlar", &"granite", &"cstone", &"stone"])
	var water_g := c.grp(&"water", [&"dwater", &"bluewash", &"tunic"])
	var bed_g := c.grp(&"bed", [&"pebble", &"sand", &"mud", &"drock"])
	var timber_g := c.grp(&"timber", [&"oak", &"doak", &"dtimber"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"fungus"])
	var timber_piles: bool = bool(opts.get("timber_piles", false))

	var water_y := -5
	var bed_y := -9
	# 1. Recessed stream channel running perpendicular to the bridge (along lx)
	var bank_w := half_w + 14
	for lz in range(-half_span - 4, half_span + 5):
		for lx in range(-bank_w, bank_w + 1):
			var in_chan := absi(lz) <= int(arch_r) + 4
			if in_chan:
				for y in range(bed_y, 0):
					if y <= bed_y + 1:
						c.put_g(lx, y, lz, bed_g)
					elif y <= water_y:
						c.put_g(lx, y, lz, water_g)
					else:
						c.clear(lx, y, lz)
			else:
				for y in range(bed_y, 0):
					var p := c.lp(lx, y, lz)
					c.put_w(p, c.stone(p, stone_g) if absi(lz) <= int(arch_r) + 6 else c.pick(c.grp(&"dirt", [&"dirt", &"mud", &"ddirt"]), p))

	# 2. Bridge masonry body, voussoir arch, cobbled deck, parapets, and end piers
	var arch_cy := float(water_y) - 1.0
	var max_arch_r := float(crown_h) - arch_cy - 2.5  # guarantee >= 2.5 vox solid stone keystone under cobbled deck!
	var eff_arch_r := minf(arch_r, max_arch_r)
	for lz in range(-half_span, half_span + 1):
		var az := absi(lz)
		# Smooth cosine deck profile: rise <= 1 voxel per 3-4 voxels run (super walkable!)
		var u := clampf(float(az) / float(half_span), 0.0, 1.0)
		var deck_y := roundi(float(crown_h) * 0.5 * (1.0 + cos(u * PI)))
		for lx in range(-half_w, half_w + 1):
			var ax := absi(lx)
			var is_parapet := ax >= half_w - 2
			var is_pier := is_parapet and (az >= half_span - 3 or az <= 2)
			var top_y := deck_y + (13 if is_pier else (10 if is_parapet else 0))
			for y in range(bed_y, top_y + 1):
				var dy := float(y) - arch_cy
				var dist := sqrt(float(lz * lz) + dy * dy)
				if dy > -1.0 and dist < eff_arch_r:
					if y > water_y:
						c.clear(lx, y, lz)
					continue
				var p := c.lp(lx, y, lz)
				var id: int
				if dy > -1.0 and dist < eff_arch_r + 2.8 and ax >= half_w - 3:
					id = Masonry.voussoir(pal, atan2(dy, float(lz)), dist) if pal.groups.has(&"ashlar") and pal.groups.has(&"mortar") else c.stone(p, coping_g)
				elif y == deck_y and not is_parapet:
					id = c.pick(cobble_g, Vector3i(p.x / 2, p.y, p.z / 2))
				elif y == top_y and is_parapet:
					id = c.shade(coping_g, 3 if float(pal.groups[coping_g].size()) > 3 else 0)
				else:
					id = c.stone(p, stone_g)
				c.put_w(p, id)
	# Optional Lakeland timber pile fender posts & horizontal walings flanking the bridge abutments
	if timber_piles:
		for sz: int in [-int(arch_r) - 2, int(arch_r) + 2]:
			for sx: int in [-half_w - 3, -half_w - 8, half_w + 2, half_w + 7]:
				c.box_t(Vector3i(sx, bed_y, sz), Vector3i(sx + 1, 5 + (1 if absi(sx) < half_w + 5 else 0), sz + 1), true, timber_g)
			c.box_t(Vector3i(-half_w - 8, 2, sz), Vector3i(-half_w - 2, 3, sz + 1), false, timber_g)
			c.box_t(Vector3i(half_w + 2, 2, sz), Vector3i(half_w + 8, 3, sz + 1), false, timber_g)
	# Warm bridgehead iron lantern post on the south-east end pier (H4 >= 32 vox clear over stand_y = 1!)
	var lp_x := half_w - 1
	var lp_z := half_span - 1
	var lp_u := clampf(float(absi(lp_z)) / float(half_span), 0.0, 1.0)
	var pier_top := roundi(float(crown_h) * 0.5 * (1.0 + cos(lp_u * PI))) + 13
	c.box_t(Vector3i(lp_x, pier_top + 1, lp_z), Vector3i(lp_x, pier_top + 25, lp_z), true, timber_g)
	for lx in range(lp_x - 2, lp_x + 1):
		c.put_g(lx, pier_top + 25, lp_z, iron_g, 0)
	for y in range(pier_top + 20, pier_top + 25):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cap := y == pier_top + 20 or y == pier_top + 24
				var corner := absi(dx) == 1 and absi(dz) == 1
				if cap or corner:
					c.put_g(lp_x - 2 + dx, y, lp_z + dz, iron_g, 1 if cap else 0)
				elif dx == 0 and dz == 0:
					c.put_g(lp_x - 2, y, lp_z, lamp_g, 0)
	c.anchors[&"lamp"] = c.lp(lp_x - 2, pier_top + 22, lp_z)
	c.anchors[&"bridge_north"] = c.lp(0, 1, -half_span - 3)
	c.anchors[&"bridge_south"] = c.lp(0, 1, half_span + 3)
	c.use_points.append(c.lp(0, 1, half_span + 4))
	c.use_points.append(c.lp(0, 1, -half_span - 4))
	return c.result(&"stone_arch_bridge")
