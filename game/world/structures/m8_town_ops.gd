class_name M8TownOps
extends RefCounted
## The 18 reusable M8 Pack A (Town, Rural & Commerce) voxel builder operations
## (docs/STRUCTURES.md §11, docs/STYLE_RULES.md, docs/SCALE.md).
##
## Ops:
##   windmill_sails, stabbur_stilts, kiln_dome, bath_pool, cistern_basin, market_stall,
##   courtyard_arch, merchant_sign, oriel_window, jetty_corbel, beacon_tower, hitching_trough,
##   herd_fencing, yurt_tent, counting_desk, bell_turret, laundry_rack, fountain_court
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above ground/floor.
##   - Every op accepts opts: {facing: Vector3i, materials: Dictionary, seed: int, ...}.
##   - Every op returns {op, origin, facing, bounds: AABB, min_p, max_p, use_points: Array, anchors: Dictionary, voxels: int}.
##   - Every solid voxel placed by every op is 6-connected to its grounded base (zero floating voxels).
##   - Cloth/banners/awnings/laundry strictly use matte non-swaying, non-glowing groups (STYLE_RULES §3.4).
##   - Deterministic only: zero bare global RNG calls.

const OP_NAMES: Array[StringName] = [
	&"windmill_sails",
	&"stabbur_stilts",
	&"kiln_dome",
	&"bath_pool",
	&"cistern_basin",
	&"market_stall",
	&"courtyard_arch",
	&"merchant_sign",
	&"oriel_window",
	&"jetty_corbel",
	&"beacon_tower",
	&"hitching_trough",
	&"herd_fencing",
	&"yurt_tent",
	&"counting_desk",
	&"bell_turret",
	&"laundry_rack",
	&"fountain_court",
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
		&"windmill_sails": return windmill_sails(vol, pal, origin, opts)
		&"stabbur_stilts": return stabbur_stilts(vol, pal, origin, opts)
		&"kiln_dome": return kiln_dome(vol, pal, origin, opts)
		&"bath_pool": return bath_pool(vol, pal, origin, opts)
		&"cistern_basin": return cistern_basin(vol, pal, origin, opts)
		&"market_stall": return market_stall(vol, pal, origin, opts)
		&"courtyard_arch": return courtyard_arch(vol, pal, origin, opts)
		&"merchant_sign": return merchant_sign(vol, pal, origin, opts)
		&"oriel_window": return oriel_window(vol, pal, origin, opts)
		&"jetty_corbel": return jetty_corbel(vol, pal, origin, opts)
		&"beacon_tower": return beacon_tower(vol, pal, origin, opts)
		&"hitching_trough": return hitching_trough(vol, pal, origin, opts)
		&"herd_fencing": return herd_fencing(vol, pal, origin, opts)
		&"yurt_tent": return yurt_tent(vol, pal, origin, opts)
		&"counting_desk": return counting_desk(vol, pal, origin, opts)
		&"bell_turret": return bell_turret(vol, pal, origin, opts)
		&"laundry_rack": return laundry_rack(vol, pal, origin, opts)
		&"fountain_court": return fountain_court(vol, pal, origin, opts)
		_:
			push_error("M8TownOps: unknown op %s" % op_name)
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
		seed_val = M8TownOps._safe_int(opts.get("seed", 1), 1)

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
		var gn: StringName = group if (group != &"" and is_instance_valid(pal) and pal.groups.has(group)) else grp(&"stone", [&"ashlar", &"dstone", &"stone"])
		if not is_instance_valid(pal) or not pal.groups.has(gn):
			return 1
		if pal.groups.has(&"mortar"):
			return Masonry.ashlar(pal, p.x, p.y, p.z, gn)
		return pal.pick(gn, p.x, p.y, p.z)

	func brick(p: Vector3i, group := &"brick") -> int:
		var gn: StringName = group if (is_instance_valid(pal) and pal.groups.has(group)) else grp(&"hearth_stone", [&"brick", &"ashlar", &"stone"])
		if pal.groups.has(&"mortar") and gn == &"brick":
			return Masonry.brick(pal, p.x, p.y, p.z, gn)
		return stone(p, gn)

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

	func put_brick(lx: int, ly: int, lz: int, group := &"brick") -> void:
		var p := lp(lx, ly, lz)
		put_w(p, brick(p, group))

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


# ===================================================================== 1. windmill_sails

## Four-arm lattice timber & matte canvas windmill sails on a heavy windshaft & iron hub.
## Standalone mode adds a grounded stone-footed timber support mast behind the hub (lz <= 0).
static func windmill_sails(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var sail_g := c.grp(&"canvas", [&"canvas", &"linen"])
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var standalone: bool = bool(opts.get("standalone", true))
	var rad: int = clampi(_safe_int(opts.get("radius", 24), 24), 14, 34)
	var blade_w: int = clampi(_safe_int(opts.get("blade_w", 6), 6), 4, 9)
	var hub_y: int = _safe_int(opts.get("hub_y", rad + 6 if standalone else 0), rad + 6 if standalone else 0)
	var base_ang := deg_to_rad(float(opts.get("angle_deg", 20.0)))

	if standalone:
		# Grounded stone footing & oak post-mill trestle supporting the windshaft
		c.box_stone(Vector3i(-5, -1, -7), Vector3i(5, 2, -1), st_g)
		c.box_t(Vector3i(-3, 2, -6), Vector3i(3, hub_y + 4, -2), true, tim_g)
		c.line6(Vector3i(-5, 2, -4), Vector3i(-2, 12, -4), tim_g, 0, 0)
		c.line6(Vector3i(5, 2, -4), Vector3i(2, 12, -4), tim_g, 0, 0)

	# Heavy horizontal windshaft projecting along +Z (lz = -4..5) & iron-strapped hub
	c.box_t(Vector3i(-2, hub_y - 2, -4), Vector3i(2, hub_y + 2, 4), false, tim_g)
	c.box_g(Vector3i(-2, hub_y - 2, 2), Vector3i(2, hub_y + 2, 3), iron_g, 0)
	c.box_g(Vector3i(-1, hub_y - 1, 5), Vector3i(1, hub_y + 1, 6), iron_g, 1)

	# Four radiating timber stocks + 6-connected lattice sail frames & matte canvas cladding!
	for arm in 4:
		var ang := base_ang + float(arm) * PI * 0.5
		var dx := cos(ang)
		var dy := sin(ang)
		var px := -dy
		var py := dx
		var tip := Vector3i(roundi(dx * float(rad)), hub_y + roundi(dy * float(rad)), 3)
		# Main structural stock (thick=1 inner half, thick=0 outer tip — 100% 6-connected!)
		var mid := Vector3i(roundi(dx * float(rad) * 0.55), hub_y + roundi(dy * float(rad) * 0.55), 3)
		c.line6(Vector3i(0, hub_y, 3), mid, tim_g, 0, 1)
		c.line6(mid, tip, tim_g, 0, 0)
		# Sail bars & canvas panels stepped strictly out from stock via 6-connected line6!
		for s in range(6, rad + 1):
			var sx := roundi(dx * float(s))
			var sy := hub_y + roundi(dy * float(s))
			var ex := roundi(dx * float(s) + px * float(blade_w))
			var ey := hub_y + roundi(dy * float(s) + py * float(blade_w))
			var is_bar := posmod(s - 6, 4) == 0 or s == rad
			if is_bar:
				c.line6(Vector3i(sx, sy, 3), Vector3i(ex, ey, 3), plk_g, 1, 0)
				c.line6(Vector3i(sx, sy, 4), Vector3i(ex, ey, 4), sail_g, 0 if (s / 4) % 2 == 0 else 1, 0)
			else:
				c.line6(Vector3i(sx, sy, 4), Vector3i(ex, ey, 4), sail_g, 0 if posmod(s, 3) != 0 else 1, 0)
			# Outer hem batten along sail trailing edge
			if s > 6:
				var pex := roundi(dx * float(s - 1) + px * float(blade_w))
				var pey := hub_y + roundi(dy * float(s - 1) + py * float(blade_w))
				c.line6(Vector3i(pex, pey, 3), Vector3i(ex, ey, 3), plk_g, 0, 0)

	c.anchors[&"windshaft"] = c.lp(0, hub_y, 4)
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"windmill_sails")


# ===================================================================== 2. stabbur_stilts

## Traditional Nordic carved mushroom-cap staddle stones & timber bearers supporting a raised storehouse.
static func stabbur_stilts(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"granite", &"ashlar", &"cobble", &"stone"])
	var tim_g := c.grp(&"timber", [&"oak", &"pinebark", &"doak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var half_x: int = clampi(_safe_int(opts.get("half_x", 18), 18), 10, 32)
	var half_z: int = clampi(_safe_int(opts.get("half_z", 14), 14), 10, 26)
	var deck_y: int = clampi(_safe_int(opts.get("deck_y", 11), 11), 8, 14)

	var xs: Array[int] = [-half_x, 0, half_x]
	if half_x < 16:
		xs = [-half_x, half_x]
	var zs: Array[int] = [-half_z, half_z]

	# Individual carved staddle piers: broad stone base -> narrow timber waist -> wide flat rodent-guard stone cap!
	for px: int in xs:
		for pz: int in zs:
			c.box_stone(Vector3i(px - 2, -2, pz - 2), Vector3i(px + 2, 1, pz + 2), st_g)
			c.box_t(Vector3i(px - 1, 2, pz - 1), Vector3i(px + 1, deck_y - 4, pz + 1), true, tim_g)
			# Wide overhanging mushroom capstone (5x5 at deck_y-3..deck_y-2)
			for dy in range(deck_y - 3, deck_y - 1):
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						if absi(dx) == 2 and absi(dz) == 2 and dy == deck_y - 3:
							continue
						c.put_stone(px + dx, dy, pz + dz, st_g)

	# Heavy longitudinal & transverse bearer beams on top of capstones (deck_y-1 .. deck_y)
	for pz: int in zs:
		c.box_t(Vector3i(-half_x - 2, deck_y - 1, pz - 1), Vector3i(half_x + 2, deck_y, pz + 1), false, tim_g)
	for px: int in xs:
		c.box_t(Vector3i(px - 1, deck_y - 1, -half_z - 2), Vector3i(px + 1, deck_y, half_z + 4), false, tim_g)

	# Front (+Z) carved porch apron & step-beam lip (clear +Z asymmetry!)
	c.box_g(Vector3i(-half_x, deck_y, -half_z), Vector3i(half_x, deck_y, half_z + 3), plk_g, -1)
	c.box_t(Vector3i(-half_x - 2, deck_y - 1, half_z + 3), Vector3i(half_x + 2, deck_y, half_z + 4), false, tim_g)

	c.anchors[&"deck"] = c.lp(0, deck_y + 1, 0)
	c.use_points.append(c.lp(0, 0, half_z + 10))
	return c.result(&"stabbur_stilts")


# ===================================================================== 3. kiln_dome

## Domed brick/stone bottle-kiln with arched firebox (+Z), glowing coal bed, iron bands & tapered flue.
static func kiln_dome(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var brk_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"stone"])
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var char_g := c.grp(&"char", [&"char", &"dark"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var rad: int = clampi(_safe_int(opts.get("radius", 11), 11), 8, 15)
	var dome_h: int = clampi(_safe_int(opts.get("dome_h", 20), 20), 15, 28)
	var flue_h: int = clampi(_safe_int(opts.get("flue_h", 12), 12), 8, 18)

	# Grounded stone hearth apron extending forward (+Z) in front of the firing mouth
	for lz in range(-rad - 1, rad + 6):
		for lx in range(-rad - 1, rad + 2):
			var d := Vector2(lx, lz).length()
			if d <= float(rad) + 1.5 or (lz >= 0 and lz <= rad + 5 and absi(lx) <= 6):
				c.put_stone(lx, -2, lz, st_g)
				c.put_stone(lx, -1, lz, st_g)
				if lz >= rad and absi(lx) <= 5:
					c.put_stone(lx, 0, lz, st_g)

	# Domed brick kiln chamber (y = 0..dome_h, solid shell thickness >= 2.6 vox -> 0 diagonal floaters!)
	for y in range(0, dome_h + 1):
		var t := clampf(float(y) / float(dome_h), 0.0, 1.0)
		var r_out := maxf(4.6, float(rad) * sqrt(maxf(0.18, 1.0 - t * t * 0.78)))
		var r_in := maxf(2.0, r_out - 2.8)
		for lz in range(-rad - 1, rad + 2):
			for lx in range(-rad - 1, rad + 2):
				var d := Vector2(lx, lz).length()
				if d > r_out:
					continue
				# Recessed arched firebox opening facing +Z (y = 1..8, lx = -3..3)
				var arch_h := 8 - (absi(lx) * absi(lx)) / 5
				var in_mouth := lz >= 2 and absi(lx) <= 3 and y >= 1 and y <= arch_h
				if in_mouth:
					if y == 1 and lz <= rad - 1:
						var hot := VoxelVolume.hash3(lx + c.seed_val, y, lz) > 0.35
						c.put_g(lx, y, lz, emb_g if hot else char_g, 0)
					elif y == 2 and absi(lx) <= 2 and lz <= rad - 3:
						c.put_g(lx, y, lz, emb_g, 0)
					continue
				if y == 0:
					c.put_brick(lx, 0, lz, brk_g)
				elif d >= r_in:
					var band := (y == 6 or y == 12) and d >= r_out - 1.0
					if band:
						c.put_g(lx, y, lz, iron_g, 0)
					else:
						c.put_brick(lx, y, lz, brk_g)
				elif y <= 2:
					var hot_core := d <= 4.0 and VoxelVolume.hash3(lx + c.seed_val, 7, lz) > 0.30
					c.put_g(lx, y, lz, emb_g if hot_core else char_g, 0)

	# Proud brick firing tunnel cheeks & iron lintel damper projecting +Z around mouth
	for y in range(0, 10):
		for sx: int in [-4, 4]:
			c.put_brick(sx, y, rad, brk_g)
			c.put_brick(sx, y, rad + 1, brk_g)
	for lx in range(-4, 5):
		c.put_g(lx, 9, rad, iron_g, 0)
		c.put_brick(lx, 10, rad, brk_g)
		c.put_brick(lx, 10, rad + 1, brk_g)

	# Tapered chimney flue crown rising above dome (y = dome_h+1 .. dome_h+flue_h)
	for dy in range(1, flue_h + 1):
		var y := dome_h + dy
		var r_f := 4.5 if dy < flue_h - 1 else 5.2
		for lz in range(-6, 7):
			for lx in range(-6, 7):
				var d := Vector2(lx, lz).length()
				if d <= r_f and d >= 1.9:
					c.put_brick(lx, y, lz, brk_g)

	c.anchors[&"hearth"] = c.lp(0, 4, rad - 2)
	c.anchors[&"smoke"] = c.lp(0, dome_h + flue_h + 1, 0)
	c.anchors[&"light"] = {pos = c.lp(0, 5, rad + 1), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, rad + 8))
	return c.result(&"kiln_dome")


# ===================================================================== 4. bath_pool

## Tiled stone bathhouse plunge pool with walkable rim steps, bronze water-spout wall & warm braziers.
static func bath_pool(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"stone"])
	var tile_a := c.grp(&"whitewash", [&"whitewash", &"plast", &"ashlar"])
	var tile_b := c.grp(&"dpaint", [&"dpaint", &"tile", &"slate"])
	var wat_g := c.grp(&"water", [&"dwater", &"bathwater"])
	var brs_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var hx: int = clampi(_safe_int(opts.get("half_x", 14), 14), 10, 22)
	var hz: int = clampi(_safe_int(opts.get("half_z", 10), 10), 8, 16)

	# Grounded tiled pool basin: rim at y=-2..3, recessed water at y=0..2, solid mosaic bed at y=-2..-1!
	for lz in range(-hz - 2, hz + 3):
		for lx in range(-hx - 2, hx + 3):
			var on_rim := absi(lx) >= hx - 1 or absi(lz) >= hz - 1
			if on_rim:
				for y in range(-2, 4):
					if y == 3:
						c.put_g(lx, y, lz, tile_a if (posmod(lx + lz, 4) != 0) else st_g, 0)
					else:
						c.put_stone(lx, y, lz, st_g)
			else:
				var chk := posmod(lx / 2 + lz / 2, 2) == 0
				c.put_g(lx, -2, lz, tile_a if chk else tile_b, 0)
				c.put_g(lx, -1, lz, tile_a if chk else tile_b, 0)
				# Walkable submerged corner entry step on +Z front (lz = hz-3..hz-2, lx = -4..4)
				if lz >= hz - 3 and absi(lx) <= 4:
					c.put_g(lx, 0, lz, tile_a, 0)
					c.put_g(lx, 1, lz, wat_g, 0)
				else:
					c.put_g(lx, 0, lz, wat_g, 0)
					c.put_g(lx, 1, lz, wat_g, 1)
				c.put_g(lx, 2, lz, wat_g, 1 if posmod(lx + lz, 5) == 0 else 0)

	# Sculpted stone spout wall at back (-Z) with bronze lion spout & continuous water stream!
	c.box_stone(Vector3i(-7, -2, -hz - 3), Vector3i(7, 17, -hz - 1), st_g)
	c.box_g(Vector3i(-8, 18, -hz - 3), Vector3i(8, 19, -hz), tile_a, 0)
	# Bronze spout boss + 6-connected pouring stream down to y=2
	c.box_g(Vector3i(-2, 11, -hz), Vector3i(2, 14, -hz + 1), brs_g, 1)
	c.put_g(0, 12, -hz + 2, brs_g, 0)
	for y in range(2, 13):
		c.put_g(0, y, -hz + 2, wat_g, y % 2)
		if y <= 4:
			c.put_g(-1, y, -hz + 2, wat_g, 1)
			c.put_g(1, y, -hz + 2, wat_g, 1)

	# Twin corner warm steam-braziers flanking the back coping (lx = ±(hx-2), lz = -hz-1)
	for sx: int in [-hx + 2, hx - 2]:
		c.box_stone(Vector3i(sx - 1, 4, -hz - 2), Vector3i(sx + 1, 9, -hz), st_g)
		c.box_g(Vector3i(sx - 1, 10, -hz - 2), Vector3i(sx + 1, 12, -hz), iron_g, 0)
		c.put_g(sx, 11, -hz - 1, emb_g, 0)
		c.put_g(sx, 12, -hz - 1, emb_g, 0)

	c.anchors[&"bath"] = c.lp(0, 3, 0)
	c.anchors[&"light"] = {pos = c.lp(0, 14, -hz + 1), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, hz + 6))
	return c.result(&"bath_pool")


# ===================================================================== 5. cistern_basin

## Vaulted stone cistern wellhead with windlass roof, suspended bucket & front (+Z) stone water trough.
static func cistern_basin(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var roof_g := c.grp(&"roof", [&"slate", &"tile", &"shingle", &"straw"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])
	var plk_g := c.grp(&"plank", [&"plank", &"wood"])
	var roof_h: int = clampi(_safe_int(opts.get("roof_h", 33), 33), 24, 36)

	# Grounded octagonal cistern parapet (r = 10, y = -3..9) & deep water fill (y = -2..4)
	for y in range(-3, 10):
		for lz in range(-10, 11):
			for lx in range(-10, 11):
				if absi(lx) + absi(lz) > 14:
					continue
				var rim := absi(lx) >= 8 or absi(lz) >= 8 or absi(lx) + absi(lz) >= 12
				if y == -3 or rim:
					c.put_stone(lx, y, lz, st_g)
				elif y <= 4:
					c.put_g(lx, y, lz, wat_g, 1 if y == 4 and posmod(lx + lz, 4) == 0 else 0)
	# Moulded coping ring at y=10
	for lz in range(-10, 11):
		for lx in range(-10, 11):
			if absi(lx) + absi(lz) <= 14 and (absi(lx) >= 8 or absi(lz) >= 8 or absi(lx) + absi(lz) >= 12):
				c.put_g(lx, 10, lz, st_g, 3 if float(pal.groups[st_g].size()) > 3 else 0)

	# Twin timber windlass posts rising from east/west parapet (y=10..roof_h)
	c.box_t(Vector3i(-10, 10, -1), Vector3i(-8, roof_h, 1), true, tim_g)
	c.box_t(Vector3i(8, 10, -1), Vector3i(10, roof_h, 1), true, tim_g)
	# Horizontal windlass drum (y=21..22) + iron crank + descending rope + oak bucket at water level!
	c.box_t(Vector3i(-8, 21, -1), Vector3i(8, 22, 1), false, plk_g)
	c.box_g(Vector3i(10, 21, 0), Vector3i(12, 21, 0), iron_g, 1)
	c.box_g(Vector3i(12, 21, 0), Vector3i(12, 25, 0), iron_g, 1)
	for y in range(5, 21):
		c.put_g(0, y, 0, rope_g, y % 2)
	c.box_g(Vector3i(-2, 4, -2), Vector3i(2, 8, 2), plk_g, 1)
	c.box_g(Vector3i(-2, 5, -2), Vector3i(2, 5, 2), iron_g, 0)
	c.box_g(Vector3i(-1, 5, -1), Vector3i(1, 7, 1), wat_g, 1)

	# Pitched wellhead hood roof (y=roof_h..roof_h+8) + transverse eaves tie-beams connecting posts (lz=-1..1) to roof eaves (lz=-7..7)!
	c.box_t(Vector3i(-10, roof_h - 1, -7), Vector3i(-8, roof_h, 7), false, tim_g)
	c.box_t(Vector3i(8, roof_h - 1, -7), Vector3i(10, roof_h, 7), false, tim_g)
	for step in 8:
		var ry := roof_h + step
		var hz := 7 - step
		for lx in range(-12, 13):
			c.put_g(lx, ry, -hz, roof_g, step % 2)
			c.put_g(lx, ry, hz, roof_g, step % 2)
			c.put_g(lx, ry - 1, -hz, tim_g, 1)
			c.put_g(lx, ry - 1, hz, tim_g, 1)
	c.box_t(Vector3i(-12, roof_h + 8, 0), Vector3i(12, roof_h + 8, 0), false, tim_g)

	# Front (+Z) projecting stone overflow spout & ground drinking trough (lz=11..17)
	c.box_stone(Vector3i(-1, 6, 10), Vector3i(1, 7, 13), st_g)
	for y in range(3, 7):
		c.put_g(0, y, 13, wat_g, 1)
	for lz in range(11, 18):
		for lx in range(-7, 8):
			var edge := absi(lx) == 7 or lz == 11 or lz == 17
			for y in range(-1, 5):
				if y <= 0 or edge:
					c.put_stone(lx, y, lz, st_g)
				elif y <= 3:
					c.put_g(lx, y, lz, wat_g, 0)

	c.anchors[&"water"] = c.lp(0, 5, 0)
	c.use_points.append(c.lp(0, 0, 21))
	return c.result(&"cistern_basin")


# ===================================================================== 6. market_stall

## Timber commerce stall with sloped matte striped awning, counter & stocked goods trays.
static func market_stall(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var aw_a := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var aw_b := c.grp(&"canvas", [&"canvas", &"linen"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp"])
	var hw: int = clampi(_safe_int(opts.get("half_w", 12), 12), 8, 16)

	# 4 corner oak posts: back posts taller (y=-1..34), front posts (y=-1..29) for sloped awning
	for sx: int in [-hw, hw - 1]:
		c.box_t(Vector3i(sx, -1, -6), Vector3i(sx + 1, 34, -5), true, tim_g)
		c.box_t(Vector3i(sx, -1, 4), Vector3i(sx + 1, 29, 5), true, tim_g)
	# Frame rails
	c.box_t(Vector3i(-hw, 33, -6), Vector3i(hw, 34, -5), false, tim_g)
	c.box_t(Vector3i(-hw, 28, 4), Vector3i(hw, 29, 5), false, tim_g)

	# Solid timber front & side counter box (y=0..11, lz=-4..4)
	for y in range(0, 12):
		for lz in range(-4, 5):
			for lx in range(-hw + 1, hw):
				var wall := y == 0 or y == 11 or lz == 4 or absi(lx) >= hw - 2
				if wall:
					c.put_g(lx, y, lz, plk_g if (y == 11 or posmod(lx, 4) != 0) else tim_g, -1)
	# Front counter lip (+Z)
	c.box_t(Vector3i(-hw, 10, 5), Vector3i(hw, 11, 6), false, plk_g)

	# Stocked goods baskets/trays on counter top (y=12..14, deterministic by seed!)
	var goods_groups: Array[StringName] = [
		c.grp(&"bread", [&"bread", &"ochre", &"straw"]),
		c.grp(&"cheese", [&"cheese", &"straw", &"ochre"]),
		c.grp(&"meat", [&"meat", &"brick", &"rpaint"]),
		c.grp(&"herb", [&"herb", &"moss", &"leaf"]),
		c.grp(&"pot", [&"pot", &"clay", &"brick"]),
		c.grp(&"rug", [&"rug", &"quilt", &"canvas"]),
	]
	for tray in 3:
		var tx := -hw + 4 + tray * ((hw * 2 - 8) / 3)
		var g_idx := posmod(c.seed_val + tray * 5, goods_groups.size())
		var gg: StringName = goods_groups[g_idx]
		c.box_g(Vector3i(tx, 12, -2), Vector3i(tx + 5, 12, 3), tim_g, 1)
		for dy in range(13, 15):
			for dz in range(-1, 3):
				for dx in range(1, 5):
					if dy == 13 or (dx >= 2 and dx <= 3 and dz >= 0 and dz <= 1):
						c.put_g(tx + dx, dy, dz, gg, (dx + dz) % 2)

	# Sloped striped matte cloth awning (STYLE_RULES §3.4: cloth NEVER sways or glows!)
	# 2 voxels thick so every sloped step is strictly 6-connected!
	for lz in range(-7, 9):
		var t := float(lz + 7) / 15.0
		var ay := roundi(lerpf(35.0, 29.0, t))
		for lx in range(-hw - 1, hw + 2):
			var stripe := posmod(lx + hw, 6) < 3
			var ag: StringName = aw_a if stripe else aw_b
			c.put_g(lx, ay, lz, ag, 0)
			c.put_g(lx, ay - 1, lz, ag, 1)
			if lz == 8 and posmod(lx + hw, 3) != 0:
				c.put_g(lx, ay - 2, lz, ag, 0)  # scalloped front valance

	# Corner stall lantern mounted cleanly onto front right post at y=25..28 (over counter, not walkway)
	c.put_g(hw, 27, 6, iron_g, 0)
	c.box_g(Vector3i(hw - 1, 24, 5), Vector3i(hw + 1, 26, 7), iron_g, 0)
	c.put_g(hw, 25, 6, lamp_g, 0)

	c.anchors[&"shop"] = c.lp(0, 0, 10)
	c.anchors[&"lamp"] = c.lp(hw, 25, 6)
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"market_stall")


# ===================================================================== 7. courtyard_arch

## Monumental masonry arcade / gate arch using Masonry.ashlar + Masonry.voussoir (clear >= 18x34!).
static func courtyard_arch(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var emb_g := c.grp(&"ember", [&"ember", &"lamp"])
	var open_hw: int = clampi(_safe_int(opts.get("open_hw", 9), 9), 7, 14)
	var pier_w: int = clampi(_safe_int(opts.get("pier_w", 6), 6), 4, 9)
	var spring_y: int = clampi(_safe_int(opts.get("spring_y", 34), 34), 32, 38)
	var arch_rise: int = clampi(_safe_int(opts.get("arch_rise", open_hw), open_hw), 4, open_hw)
	var depth_h: int = clampi(_safe_int(opts.get("depth_half", 3), 3), 2, 5)
	var total_hw := open_hw + pier_w
	var top_pad := 1 if arch_rise < open_hw else 5
	var top_y := spring_y + arch_rise + top_pad

	# Grounded piers & moulded plinths + outward/front capitals (never intrude inward into ±open_hw!)
	for side: int in [-1, 1]:
		var x_a := side * (open_hw + 1)
		var x_b := side * total_hw
		var lo_x := mini(x_a, x_b)
		var hi_x := maxi(x_a, x_b)
		c.box_stone(Vector3i(lo_x, -2, -depth_h), Vector3i(hi_x, top_y, depth_h), st_g)
		c.box_stone(Vector3i(lo_x - (1 if side < 0 else 0), -2, -depth_h - 1), Vector3i(hi_x + (1 if side > 0 else 0), 4, depth_h + 1), st_g)
		c.box_g(Vector3i(lo_x - (1 if float(side) < 0 else 0), spring_y - 1, -depth_h - 1), Vector3i(hi_x + (1 if float(side) > 0 else 0), spring_y, depth_h + 1), st_g, 3 if float(pal.groups[st_g].size()) > 3 else 0)

	# Spandrel wall & voussoir semicircular/segmental arch ring (clear height >= spring_y >= 32 everywhere!)
	var rx := float(open_hw) + 0.25
	var ry := float(arch_rise) + 0.25
	for y in range(spring_y, top_y + 1):
		for lx in range(-open_hw, open_hw + 1):
			var dy := float(y - spring_y)
			var ell := (float(lx) * float(lx)) / (rx * rx) + (dy * dy) / (ry * ry)
			if ell < 1.0:
				continue
			var dist := Vector2(float(lx), dy).length()
			for lz in range(-depth_h, depth_h + 1):
				var p := c.lp(lx, y, lz)
				if ell <= 1.75 and pal.groups.has(&"ashlar") and pal.groups.has(&"mortar"):
					var ang := atan2(dy, float(lx))
					c.put_w(p, Masonry.voussoir(pal, ang, maxf(0.0, dist - float(open_hw))))
				else:
					c.put_stone(lx, y, lz, st_g)

	# Cornice cap + proud front (+Z) central keystone & flanking wall torches (asymmetric +Z!)
	if arch_rise >= open_hw:
		c.box_g(Vector3i(-total_hw - 1, top_y + 1, -depth_h - 1), Vector3i(total_hw + 1, top_y + 2, depth_h + 1), st_g, 3 if float(pal.groups[st_g].size()) > 3 else 0)
	c.box_stone(Vector3i(-2, spring_y + arch_rise, depth_h + 1), Vector3i(2, mini(top_y, spring_y + arch_rise + 4), depth_h + 2), st_g)
	for sx: int in [-open_hw - 3, open_hw + 3]:
		c.box_g(Vector3i(sx, 20, depth_h + 1), Vector3i(sx, 23, depth_h + 2), iron_g, 0)
		c.put_g(sx, 24, depth_h + 2, emb_g, 0)

	c.anchors[&"gate"] = c.lp(0, 0, 0)
	c.anchors[&"light"] = {pos = c.lp(0, 26, depth_h + 3), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, depth_h + 8))
	return c.result(&"courtyard_arch")


# ===================================================================== 8. merchant_sign

## Hanging timber-and-iron guild/inn signboard mounted >= 33 vox clear (H4 compliant!).
static func merchant_sign(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"rpaint", &"dpaint", &"plank"])
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"straw"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp"])

	# Grounded stone-collared timber post (lx=-1..0, lz=-1..0, y=-2..46)
	c.box_stone(Vector3i(-2, -2, -2), Vector3i(1, 3, 1), st_g)
	c.box_t(Vector3i(-1, 3, -1), Vector3i(0, 46, 0), true, tim_g)
	c.box_g(Vector3i(-1, 47, -1), Vector3i(0, 47, 0), gold_g, 1)

	# Wrought-iron scroll bracket projecting +Z at y=43..44 (strictly above H4!)
	c.box_g(Vector3i(0, 43, 1), Vector3i(0, 44, 15), iron_g, 0)
	c.line6(Vector3i(0, 36, 1), Vector3i(0, 43, 8), iron_g, 1, 0)
	c.put_g(0, 45, 14, iron_g, 1)
	c.put_g(0, 45, 15, iron_g, 1)

	# Hanging iron loops (y=42) + framed painted wooden signboard (y=33..41, lz=4..13 -> bottom y=33 >= 32!)
	c.put_g(0, 42, 5, iron_g, 1)
	c.put_g(0, 42, 12, iron_g, 1)
	for y in range(33, 42):
		for lz in range(4, 14):
			var rim := y == 33 or y == 41 or lz == 4 or lz == 13
			c.put_g(0, y, lz, iron_g if rim else plk_g, 0 if rim else (0 if y % 2 == 0 else 1))
	# Raised gold emblem motif on both faces (lx = -1 and +1)
	var motif := posmod(c.seed_val, 3)
	for sx: int in [-1, 1]:
		if motif == 0:
			# Goblet / Chalice (Inn)
			c.box_g(Vector3i(sx, 38, 7), Vector3i(sx, 39, 10), gold_g, 1)
			c.box_g(Vector3i(sx, 35, 8), Vector3i(sx, 37, 9), gold_g, 0)
			c.box_g(Vector3i(sx, 35, 7), Vector3i(sx, 35, 10), gold_g, 1)
		elif motif == 1:
			# Balance scales (Merchant / Exchange)
			c.box_g(Vector3i(sx, 35, 8), Vector3i(sx, 39, 9), gold_g, 1)
			c.box_g(Vector3i(sx, 39, 6), Vector3i(sx, 39, 11), gold_g, 1)
			c.put_g(sx, 37, 6, gold_g, 0)
			c.put_g(sx, 37, 11, gold_g, 0)
		else:
			# Key / Horseshoe (Posting / Guild)
			c.box_g(Vector3i(sx, 37, 6), Vector3i(sx, 38, 11), gold_g, 1)
			c.box_g(Vector3i(sx, 36, 6), Vector3i(sx, 39, 7), gold_g, 0)
			c.put_g(sx, 36, 10, gold_g, 1)
			c.put_g(sx, 36, 11, gold_g, 1)

	# Tip lantern hanging at lz=15 (y=38..42)
	c.box_g(Vector3i(-1, 38, 14), Vector3i(1, 42, 16), iron_g, 0)
	c.put_g(0, 39, 15, lamp_g, 0)
	c.put_g(0, 40, 15, lamp_g, 0)
	c.put_g(0, 41, 15, lamp_g, 0)

	c.anchors[&"lamp"] = c.lp(0, 40, 15)
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"merchant_sign")


# ===================================================================== 9. oriel_window

## Projecting corbelled timber bay/oriel window with leaded glazing & mini pitched hood roof.
static func oriel_window(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var pl_g := c.grp(&"plaster", [&"whitewash", &"plast", &"ochre"])
	var pane_g := c.grp(&"pane", [&"pane", &"glass", &"dark"])
	var lead_g := c.grp(&"lead", [&"lead", &"iron"])
	var roof_g := c.grp(&"roof", [&"tile", &"slate", &"shingle", &"straw"])
	var standalone: bool = bool(opts.get("standalone", true))
	var sill_y: int = _safe_int(opts.get("sill_y", 18), 18)

	if standalone:
		# Grounded supporting timber-framed wall section behind the oriel (lz=-2..0)
		c.box_g(Vector3i(-10, -1, -2), Vector3i(10, sill_y + 22, 0), pl_g, -1)
		c.box_t(Vector3i(-10, -1, -2), Vector3i(-9, sill_y + 22, 0), true, tim_g)
		c.box_t(Vector3i(9, -1, -2), Vector3i(10, sill_y + 22, 0), true, tim_g)

	# Carved stepped oak corbel brackets rising under bay floor (sill_y-5 .. sill_y)
	for cx: int in [-8, -3, 3, 8]:
		for k in 6:
			var y := sill_y - 5 + k
			c.box_t(Vector3i(cx, y, 1), Vector3i(cx + 1, y, 2 + k), false, tim_g)
	# Projecting bay floor apron & carved sill (y = sill_y .. sill_y+2, lz = 1..7)
	c.box_t(Vector3i(-9, sill_y, 1), Vector3i(9, sill_y + 1, 7), false, tim_g)
	c.box_g(Vector3i(-8, sill_y + 2, 1), Vector3i(8, sill_y + 4, 7), pl_g, -1)
	c.box_t(Vector3i(-9, sill_y + 2, 7), Vector3i(9, sill_y + 4, 7), false, tim_g)

	# Glazed 3-sided bay window walls (y = sill_y+5 .. sill_y+14)
	for y in range(sill_y + 5, sill_y + 15):
		for lx in range(-8, 9):
			var mullion := absi(lx) == 8 or absi(lx) == 3
			if mullion:
				c.put_g(lx, y, 7, tim_g, 0)
			else:
				var is_lead := posmod(lx + y, 4) == 0 or posmod(lx - y, 4) == 0
				c.put_g(lx, y, 7, lead_g if is_lead else pane_g, 0)
		for lz in range(1, 7):
			var side_m := lz == 4
			for sx: int in [-8, 8]:
				if side_m:
					c.put_g(sx, y, lz, tim_g, 0)
				else:
					var is_lead := posmod(lz + y, 4) == 0 or posmod(lz - y, 4) == 0
					c.put_g(sx, y, lz, lead_g if is_lead else pane_g, 0)
	# Head beam & mini pitched hood roof (y = sill_y+15 .. sill_y+21)
	c.box_t(Vector3i(-9, sill_y + 15, 1), Vector3i(9, sill_y + 16, 8), false, tim_g)
	for step in 6:
		var ry := sill_y + 17 + step
		var rz := 8 - step
		if rz < 1:
			break
		c.box_g(Vector3i(-10 + step / 2, ry, 1), Vector3i(10 - step / 2, ry, rz), roof_g, step % 2)

	c.anchors[&"oriel"] = c.lp(0, sill_y + 10, 8)
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"oriel_window")


# ===================================================================== 10. jetty_corbel

## Timber-frame upper-storey overhang corbel & exposed joist-end row along +Z.
static func jetty_corbel(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var pl_g := c.grp(&"plaster", [&"whitewash", &"plast"])
	var standalone: bool = bool(opts.get("standalone", true))
	var half_w: int = clampi(_safe_int(opts.get("half_w", 16), 16), 8, 32)
	var beam_y: int = _safe_int(opts.get("beam_y", 34), 34)

	if standalone:
		# Grounded supporting lower timber frame wall (lz=-2..0, y=-1..beam_y+5)
		c.box_g(Vector3i(-half_w, -1, -2), Vector3i(half_w, beam_y + 4, 0), pl_g, -1)
		for lx in range(-half_w, half_w + 1, 8):
			c.box_t(Vector3i(lx, -1, -2), Vector3i(mini(lx + 1, half_w), beam_y + 4, 0), true, tim_g)

	# Carved curved corbel knees every 8 voxels (y = beam_y-5 .. beam_y-1, lz = 1..4)
	for lx in range(-half_w, half_w + 1, 8):
		for k in 5:
			var y := beam_y - 5 + k
			c.box_t(Vector3i(lx, y, 1), Vector3i(mini(lx + 1, half_w), y, 1 + k), false, tim_g)
	# Projecting exposed floor joists every 4 voxels (y = beam_y .. beam_y+1, lz = 1..5)
	for lx in range(-half_w, half_w + 1, 4):
		c.box_t(Vector3i(lx, beam_y, 1), Vector3i(mini(lx + 1, half_w), beam_y + 1, 5), false, tim_g)
	# Moulded bressummer fascia beam running full width (y = beam_y+1 .. beam_y+3, lz = 4..5)
	c.box_t(Vector3i(-half_w - 1, beam_y + 1, 3), Vector3i(half_w + 1, beam_y + 3, 5), false, tim_g)
	# Upper wall sill stub showing proud timber studs
	c.box_g(Vector3i(-half_w, beam_y + 4, 3), Vector3i(half_w, beam_y + 5, 4), pl_g, -1)
	for lx in range(-half_w, half_w + 1, 8):
		c.box_t(Vector3i(lx, beam_y + 4, 3), Vector3i(mini(lx + 1, half_w), beam_y + 5, 5), true, tim_g)

	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"jetty_corbel")


# ===================================================================== 11. beacon_tower

## Signal fire-beacon brazier frame on timber-braced crib with blazing log pyre & FIRE anchor.
static func beacon_tower(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone", &"stone"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var bark_g := c.grp(&"bark", [&"pinebark", &"bark", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var char_g := c.grp(&"char", [&"char", &"dark"])
	var emb_g := c.grp(&"ember", [&"hot", &"ember", &"lamp"])
	var hgt: int = clampi(_safe_int(opts.get("height", 36), 36), 24, 52)

	# Stepped octagonal stone plinth base (y=-2..6) + front (+Z) stone loading step
	for y in range(-2, 7):
		var rr := 8 if y < 3 else 7
		for lz in range(-rr, rr + 1):
			for lx in range(-rr, rr + 1):
				if absi(lx) + absi(lz) <= rr + rr / 2:
					c.put_stone(lx, y, lz, st_g)
	c.box_stone(Vector3i(-4, -2, 7), Vector3i(4, 2, 10), st_g)

	# Four battered heavy timber legs + diagonal X-braces rising to platform y = hgt - 12
	var plat_y := hgt - 12
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			c.line6(Vector3i(sx * 6, 6, sz * 6), Vector3i(sx * 4, plat_y, sz * 4), tim_g, 0, 1)
	c.line6(Vector3i(-5, 8, 5), Vector3i(4, plat_y - 2, 4), tim_g, 1, 0)
	c.line6(Vector3i(5, 8, 5), Vector3i(-4, plat_y - 2, 4), tim_g, 1, 0)
	c.line6(Vector3i(-5, 8, -5), Vector3i(4, plat_y - 2, -4), tim_g, 1, 0)
	c.line6(Vector3i(5, 8, -5), Vector3i(-4, plat_y - 2, -4), tim_g, 1, 0)

	# Stone hearth fire-plate & flared wrought-iron beacon cradle (y = plat_y .. plat_y+11)
	c.box_stone(Vector3i(-6, plat_y, -6), Vector3i(6, plat_y + 2, 6), st_g)
	for dy in range(3, 12):
		var y := plat_y + dy
		var r := 5 if dy < 7 else 6
		for lz in range(-r, r + 1):
			for lx in range(-r, r + 1):
				var edge := absi(lx) == r or absi(lz) == r
				var collar := dy == 7 and (absi(lx) >= 5 or absi(lz) >= 5)
				if collar or (edge and (dy == 3 or dy == 7 or dy == 11 or posmod(lx + lz, 2) == 0)):
					c.put_g(lx, y, lz, iron_g, 1 if dy == 11 else 0)
	# Crisscrossed firewood logs & blazing ember crown inside the cradle!
	for dy in range(3, 11):
		var cr := 4 if dy < 7 else (3 if dy < 9 else 2)
		for lz in range(-cr, cr + 1):
			for lx in range(-cr, cr + 1):
				if absi(lx) + absi(lz) <= cr + 2:
					var hot := dy >= 7 or VoxelVolume.hash3(lx + c.seed_val, dy, lz) > 0.45
					c.put_g(lx, plat_y + dy, lz, emb_g if hot else (bark_g if dy <= 4 else char_g), 0 if dy >= 8 else 1)

	c.anchors[&"light"] = {pos = c.lp(0, plat_y + 12, 0), kind = &"FIRE"}
	c.anchors[&"beacon"] = c.lp(0, plat_y + 10, 0)
	c.use_points.append(c.lp(0, 0, 14))
	return c.result(&"beacon_tower")


# ===================================================================== 12. hitching_trough

## Roadside horse hitching rail with iron tie rings, stone/wood water trough & golden hay bale.
static func hitching_trough(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var straw_g := c.grp(&"thatch", [&"straw", &"ochre", &"reedthatch"])

	# Hitching rail along X at lz=-3..-2 (3 grounded oak posts + horizontal rail + iron tie rings on +Z)
	for px: int in [-13, 0, 13]:
		c.box_t(Vector3i(px - 1, -1, -3), Vector3i(px, 14, -2), true, tim_g)
	c.box_t(Vector3i(-14, 11, -3), Vector3i(14, 12, -2), false, tim_g)
	for rx: int in [-7, 7]:
		c.put_g(rx, 11, -1, iron_g, 1)
		c.put_g(rx, 10, -1, iron_g, 0)

	# Oak-banded water trough on +Z side (lx=-11..5, lz=1..6, y=-1..6)
	for y in range(-1, 7):
		for lz in range(1, 7):
			for lx in range(-11, 6):
				var wall := y <= 0 or lx == -11 or lx == 5 or lz == 1 or lz == 6
				if wall:
					var band := (lx == -8 or lx == 2) and y >= 1
					c.put_g(lx, y, lz, iron_g if band else plk_g, 0 if band else -1)
				elif y <= 5:
					c.put_g(lx, y, lz, wat_g, 1 if y == 5 and posmod(lx + lz, 3) == 0 else 0)

	# Stacked golden hay bale beside trough (lx=8..14, lz=1..5, y=0..5)
	c.box_g(Vector3i(8, 0, 1), Vector3i(14, 5, 5), straw_g, -1)
	for lz in range(1, 6):
		c.put_g(10, 5, lz, c.grp(&"rope", [&"rope", &"timber"]), 0)
		c.put_g(12, 5, lz, c.grp(&"rope", [&"rope", &"timber"]), 0)

	c.anchors[&"trough"] = c.lp(-3, 6, 3)
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"hitching_trough")


# ===================================================================== 13. herd_fencing

## Rustic dry-stone & wattle paddock corner with open timber pasture gate, stone cairn & fleece bales.
static func herd_fencing(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cobble", [&"cobble", &"ashlar", &"stone"])
	var tim_g := c.grp(&"timber", [&"oak", &"bark", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"wood"])
	var wool_g := c.grp(&"linen", [&"linen", &"canvas", &"whitewash"])

	# Low dry-stone boundary wall along -Z (lx=-14..14, lz=-10..-8) & -X (lx=-14..-12, lz=-10..8)
	for lx in range(-14, 15):
		var h := 9 + int(VoxelVolume.hash3(lx + c.seed_val, 3, 11) * 2.5)
		c.box_stone(Vector3i(lx, -1, -10), Vector3i(lx, h, -8), st_g)
	for lz in range(-10, 9):
		var h := 9 + int(VoxelVolume.hash3(5, lz + c.seed_val, 13) * 2.5)
		c.box_stone(Vector3i(-14, -1, lz), Vector3i(-12, h, lz), st_g)

	# Timber post-and-rail fence along +X (lx=13..14, lz=-8..8)
	for pz: int in [-8, 0, 8]:
		c.box_t(Vector3i(13, -1, pz), Vector3i(14, 13, pz + 1), true, tim_g)
	for ry: int in [5, 10]:
		c.box_t(Vector3i(13, ry, -8), Vector3i(14, ry + 1, 8), false, plk_g)

	# Front (+Z) timber gate posts leaving clear central opening, plus stacked stone cairn on SW corner
	c.box_t(Vector3i(-11, -1, 8), Vector3i(-10, 15, 9), true, tim_g)
	c.box_t(Vector3i(10, -1, 8), Vector3i(11, 15, 9), true, tim_g)
	# Open wooden gate wing swung outward along -X side
	c.box_t(Vector3i(-11, 4, 9), Vector3i(-10, 5, 15), false, plk_g)
	c.box_t(Vector3i(-11, 10, 9), Vector3i(-10, 11, 15), false, plk_g)
	c.box_t(Vector3i(-11, 4, 15), Vector3i(-10, 11, 15), true, tim_g)

	# Stacked wool/fleece bales tucked inside NW corner of paddock
	c.box_g(Vector3i(-10, 0, -6), Vector3i(-4, 4, -2), wool_g, -1)
	c.box_g(Vector3i(-3, 0, -6), Vector3i(2, 4, -2), wool_g, -1)
	c.box_g(Vector3i(-8, 5, -5), Vector3i(-2, 8, -3), wool_g, 0)

	c.use_points.append(c.lp(0, 0, 14))
	return c.result(&"herd_fencing")


# ===================================================================== 14. yurt_tent

## Round nomad felt/hide herder tent (yurt/ger) with patterned matte belly bands, conical roof,
## crown smoke-ring (`toono`) and tall walkable +Z doorway (>= 14 wide x 33 tall!).
static func yurt_tent(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var felt_g := c.grp(&"canvas", [&"canvas", &"linen", &"whitewash"])
	var band_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var rug_g := c.grp(&"rug", [&"rug", &"quilt", &"rpaint"])
	var st_g := c.grp(&"stone", [&"cobble", &"ashlar", &"stone"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot"])
	var rad: int = clampi(_safe_int(opts.get("radius", 22), 22), 18, 28)
	var wall_h := 33

	# Grounded circular floor deck (y=-1) with patterned woven nomad rug in center!
	for lz in range(-rad - 2, rad + 3):
		for lx in range(-rad - 2, rad + 3):
			var d := Vector2(lx, lz).length()
			if d <= float(rad) + 1.5:
				var in_rug := d <= float(rad) - 5.0
				if in_rug:
					var pat := posmod(lx + lz, 5) == 0 or d >= float(rad) - 6.5
					c.put_g(lx, -1, lz, rug_g, 2 if pat else 0)
				else:
					c.put_g(lx, -1, lz, tim_g, 1)

	# Cylindrical matte felt wall (y=0..wall_h) with patterned decorative bands & wide +Z carved portal
	for y in range(0, wall_h + 1):
		for lz in range(-rad - 1, rad + 2):
			for lx in range(-rad - 1, rad + 2):
				var d := Vector2(lx, lz).length()
				if d < float(rad) - 1.9 or d > float(rad) + 0.5:
					continue
				# Wide walkable +Z doorway (lx = -7..7, y = 0..32 -> 15 wide x 33 tall clear!)
				if lz > 0 and absi(lx) <= 7 and y < wall_h:
					continue
				if y == 0 or y == wall_h:
					c.put_g(lx, y, lz, tim_g, 0)
				elif y == 12 or y == 13 or y == 25 or y == 26:
					c.put_g(lx, y, lz, band_g, 0 if posmod(lx + lz, 4) < 2 else 2)
				else:
					c.put_g(lx, y, lz, felt_g, 0 if posmod(lx + lz, 7) != 0 else 1)

	# Carved timber doorway frame & projecting lintel hood facing +Z (lz = rad-2 .. rad+2)
	for sx: int in [-8, 8]:
		c.box_t(Vector3i(sx - (1 if sx < 0 else 0), 0, rad - 3), Vector3i(sx + (0 if sx < 0 else 1), wall_h + 2, rad + 1), true, tim_g)
	c.box_t(Vector3i(-9, wall_h, rad - 3), Vector3i(9, wall_h + 2, rad + 2), false, tim_g)
	c.box_g(Vector3i(-9, wall_h + 3, rad - 2), Vector3i(9, wall_h + 3, rad + 2), band_g, 0)

	# Conical yurt roof (y = wall_h+1 .. wall_h+15, shell >= 2.6 vox thick -> 100% 6-connected!)
	var roof_h := 15
	for dy in range(1, roof_h + 1):
		var y := wall_h + dy
		var r_out := lerpf(float(rad) + 1.0, 5.2, float(dy) / float(roof_h))
		var r_in := maxf(3.0, r_out - 2.8)
		for lz in range(-rad - 2, rad + 3):
			for lx in range(-rad - 2, rad + 3):
				var d := Vector2(lx, lz).length()
				if d <= r_out and d >= r_in:
					var rib := posmod(roundi(atan2(float(lz), float(lx)) * 8.0 / PI), 2) == 0 and d <= r_in + 1.1
					if dy == roof_h:
						c.put_g(lx, y, lz, tim_g, 0)  # wooden toono smoke-ring crown!
					elif rib:
						c.put_g(lx, y, lz, tim_g, 1)
					else:
						c.put_g(lx, y, lz, felt_g if dy < roof_h - 2 else band_g, 0 if dy % 2 == 0 else 1)

	# Low central brazier hearth ring inside center (small r=3, y=0..2 -> easily walked around!)
	for lz in range(-3, 4):
		for lx in range(-3, 4):
			var d := Vector2(lx, lz).length()
			if d <= 3.2:
				if d >= 2.0:
					c.put_stone(lx, 0, lz, st_g)
					c.put_stone(lx, 1, lz, st_g)
				else:
					c.put_g(lx, 0, lz, emb_g, 0)
					if d <= 1.2:
						c.put_g(lx, 1, lz, emb_g, 0)

	c.anchors[&"door"] = c.lp(0, 0, rad)
	c.anchors[&"hearth"] = c.lp(0, 2, 0)
	c.anchors[&"light"] = {pos = c.lp(0, 6, 0), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, rad + 8))
	return c.result(&"yurt_tent")


# ===================================================================== 15. counting_desk

## Merchant/banker's brass-trimmed counting desk with ledger, balance scales, coin piles & iron strongbox.
static func counting_desk(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"dplank", &"plank", &"wood"])
	var rug_g := c.grp(&"rug", [&"dpaint", &"rug", &"rpaint"])
	var brs_g := c.grp(&"brass", [&"brass", &"gold"])
	var gold_g := c.grp(&"gold", [&"gold", &"straw"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var pap_g := c.grp(&"linen", [&"linen", &"canvas", &"whitewash"])
	var book_g := c.grp(&"book", [&"book", &"rpaint", &"rug"])

	# Grounded paneled oak counting desk (lx=-10..4, lz=-4..3, y=0..12)
	for y in range(0, 13):
		for lz in range(-4, 4):
			for lx in range(-10, 5):
				var top := y >= 11
				var side := lx == -10 or lx == 4 or lz == 3
				var leg := (lx <= -9 or lx >= 3) and (lz <= -3 or lz >= 2)
				if top or side or leg:
					var brass_trim := (lx == -10 or lx == 4) and (lz == 3) and (y == 1 or y == 11)
					if brass_trim:
						c.put_g(lx, y, lz, brs_g, 1)
					elif y == 12 and absi(lx + 3) <= 5 and absi(lz) <= 2:
						c.put_g(lx, y, lz, rug_g, 0)  # green/crimson baize counting cloth
					else:
						c.put_g(lx, y, lz, plk_g if y == 12 else tim_g, 1 if side else 0)
	# Open ledger book (lx=-8..-3, lz=-1..2, y=13..14)
	c.box_g(Vector3i(-8, 13, -1), Vector3i(-3, 13, 2), book_g, 0)
	c.box_g(Vector3i(-8, 14, -1), Vector3i(-6, 14, 2), pap_g, 0)
	c.box_g(Vector3i(-5, 14, -1), Vector3i(-3, 14, 2), pap_g, 1)
	# Brass balance scales (lx=-1..3, lz=0, y=13..18)
	c.box_g(Vector3i(0, 13, -1), Vector3i(2, 13, 1), brs_g, 0)
	c.box_g(Vector3i(1, 14, 0), Vector3i(1, 18, 0), brs_g, 1)
	c.box_g(Vector3i(-1, 18, 0), Vector3i(3, 18, 0), brs_g, 1)
	c.box_g(Vector3i(-1, 16, 0), Vector3i(-1, 17, 0), iron_g, 0)
	c.box_g(Vector3i(3, 16, 0), Vector3i(3, 17, 0), iron_g, 0)
	c.put_g(-1, 16, 1, gold_g, 1)
	c.put_g(3, 16, 1, gold_g, 1)
	# Stacked gold coins on desk corner
	c.put_g(-9, 13, 1, gold_g, 1)
	c.put_g(-9, 14, 1, gold_g, 0)
	c.put_g(-9, 13, 2, gold_g, 1)

	# Heavy iron-strapped treasury strongbox right beside desk (lx=6..13, lz=-4..2, y=0..8)
	for y in range(0, 9):
		for lz in range(-4, 3):
			for lx in range(6, 14):
				var band := lx == 7 or lx == 12 or y == 0 or y == 8
				c.put_g(lx, y, lz, iron_g if band else tim_g, 0 if band else 1)
	c.box_g(Vector3i(9, 4, 3), Vector3i(10, 6, 3), brs_g, 1)  # brass front lockplate (+Z)

	# Clerk's wooden stool behind desk (lx=-4..-1, lz=-7..-5, y=0..7)
	c.box_t(Vector3i(-4, 0, -7), Vector3i(-4, 6, -7), true, tim_g)
	c.box_t(Vector3i(-1, 0, -7), Vector3i(-1, 6, -7), true, tim_g)
	c.box_t(Vector3i(-4, 0, -5), Vector3i(-4, 6, -5), true, tim_g)
	c.box_t(Vector3i(-1, 0, -5), Vector3i(-1, 6, -5), true, tim_g)
	c.box_g(Vector3i(-4, 7, -7), Vector3i(-1, 7, -5), plk_g, 0)

	c.anchors[&"desk"] = c.lp(-3, 13, 0)
	c.use_points.append(c.lp(-3, 0, 8))
	return c.result(&"counting_desk")


# ===================================================================== 16. bell_turret

## Civic timber-and-slate belfry / bell-cote turret with hanging bronze bell & weathervane spire.
static func bell_turret(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])
	var roof_g := c.grp(&"roof", [&"slate", &"tile", &"shingle"])
	var brs_g := c.grp(&"brass", [&"brass", &"gold"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var st_g := c.grp(&"stone", [&"ashlar", &"stone"])

	# Grounded square plinth collar (y=-2..7)
	c.box_stone(Vector3i(-7, -2, -7), Vector3i(7, 3, 7), st_g)
	c.box_t(Vector3i(-7, 4, -7), Vector3i(7, 8, 7), false, plk_g)

	# Four heavy corner posts rising to belfry plate (y=8..26) + louvered waist apron (y=8..13)
	for sx: int in [-6, 5]:
		for sz: int in [-6, 5]:
			c.box_t(Vector3i(sx, 8, sz), Vector3i(sx + 1, 26, sz + 1), true, tim_g)
	for y in range(8, 14):
		for u in range(-5, 6):
			c.put_g(u, y, -6, plk_g if y % 2 == 0 else tim_g, 1)
			c.put_g(u, y, 6, plk_g if y % 2 == 0 else tim_g, 1)
			c.put_g(-6, y, u, plk_g if y % 2 == 0 else tim_g, 1)
			c.put_g(6, y, u, plk_g if y % 2 == 0 else tim_g, 1)

	# Upper belfry tie beams & iron bell-yoke crossbeam (y=25..26)
	c.box_t(Vector3i(-7, 25, -7), Vector3i(7, 26, -5), false, tim_g)
	c.box_t(Vector3i(-7, 25, 5), Vector3i(7, 26, 7), false, tim_g)
	c.box_t(Vector3i(-7, 25, -7), Vector3i(-5, 26, 7), false, tim_g)
	c.box_t(Vector3i(5, 25, -7), Vector3i(7, 26, 7), false, tim_g)
	c.box_t(Vector3i(-6, 25, -1), Vector3i(6, 26, 1), false, tim_g)

	# Cast bronze alarm bell suspended strictly 6-connected from yoke (y=16..24) + iron clapper!
	c.box_g(Vector3i(-1, 23, -1), Vector3i(1, 24, 1), iron_g, 0)
	for dy in range(0, 7):
		var y := 22 - dy
		var r := 1 if dy < 2 else (2 if dy < 5 else 3)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					var inner_r := 2 if dy <= 5 else 3
					var hollow := dy >= 4 and absi(dx) < inner_r and absi(dz) < inner_r
					if not hollow:
						c.put_g(dx, y, dz, brs_g, 1 if dy % 2 == 0 else 0)
	# Iron clapper connected inside crown down to y=15
	for y in range(15, 23):
		c.put_g(0, y, 0, iron_g, 1)

	# Steep pyramidal slate/shingle spire cap (y=27..41) + asymmetric +Z pointing iron weathervane!
	for step in 14:
		var ry := 27 + step
		var hw := maxi(0, 8 - (step * 8) / 13)
		c.box_g(Vector3i(-hw, ry, -hw), Vector3i(hw, ry, hw), roof_g, step % 2)
	c.box_g(Vector3i(0, 41, 0), Vector3i(0, 47, 0), iron_g, 1)
	c.box_g(Vector3i(0, 45, -3), Vector3i(0, 45, 5), brs_g, 1)
	c.put_g(0, 46, 4, brs_g, 1)
	c.put_g(0, 44, 4, brs_g, 1)
	c.box_g(Vector3i(0, 44, -3), Vector3i(0, 46, -2), brs_g, 0)

	c.anchors[&"bell"] = c.lp(0, 19, 0)
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"bell_turret")


# ===================================================================== 17. laundry_rack

## Grounded courtyard/tenement timber drying rack with matte non-swaying linens & oak wash tub.
static func laundry_rack(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"wood", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"plank", &"wood"])
	var lin_g := c.grp(&"linen", [&"linen", &"canvas"])
	var rug_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var wat_g := c.grp(&"water", [&"dwater"])

	# Twin grounded oak trestle posts (lx=-11 and lx=11, y=-1..22) with stabilizing foot skids
	for sx: int in [-11, 11]:
		c.box_t(Vector3i(sx, -1, -4), Vector3i(sx, 1, 4), false, tim_g)
		c.box_t(Vector3i(sx, 0, 0), Vector3i(sx, 22, 0), true, tim_g)
		c.line6(Vector3i(sx, 1, -3), Vector3i(sx, 6, 0), tim_g, 0, 0)
		c.line6(Vector3i(sx, 1, 3), Vector3i(sx, 6, 0), tim_g, 0, 0)
	# Top horizontal rail (y=21..22)
	c.box_t(Vector3i(-11, 21, 0), Vector3i(11, 22, 0), false, tim_g)

	# Draped matte non-swaying sheets & tunics hanging cleanly from the bar (STYLE_RULES §3.4!)
	var cloths := [
		[-9, -4, 12, lin_g, 0],
		[-2, 3, 14, rug_g, 0],
		[5, 9, 13, lin_g, 1],
	]
	for item: Array in cloths:
		var x0: int = item[0]
		var x1: int = item[1]
		var bot_y: int = item[2]
		var cg: StringName = item[3]
		var sh: int = item[4]
		for y in range(bot_y, 22):
			for lx in range(x0, x1 + 1):
				c.put_g(lx, y, 1, cg, sh if posmod(lx + y, 3) != 0 else (sh + 1) % 2)
				if y >= 20:
					c.put_g(lx, y, 0, cg, sh)

	# Grounded circular oak wash tub filled with water on +Z front (lx=-5..1, lz=4..10, y=0..6)
	for y in range(0, 7):
		for lz in range(4, 11):
			for lx in range(-5, 2):
				var d := Vector2(lx + 2.0, lz - 7.0).length()
				if d <= 3.4:
					if y == 0 or d >= 2.2:
						c.put_g(lx, y, lz, iron_g if (y == 2 or y == 5) else plk_g, 0)
					elif y <= 5:
						c.put_g(lx, y, lz, wat_g, 1 if y == 5 else 0)

	c.use_points.append(c.lp(0, 0, 14))
	return c.result(&"laundry_rack")


# ===================================================================== 18. fountain_court

## Carved octagonal civic courtyard stone fountain with tiered water basin & bronze finial spout.
static func fountain_court(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"stone"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var brs_g := c.grp(&"brass", [&"brass", &"gold"])
	var rad: int = clampi(_safe_int(opts.get("radius", 12), 12), 9, 16)

	# Grounded octagonal outer stone basin (y=-2..7) + water surface (y=2..5)
	for y in range(-2, 8):
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				if absi(lx) + absi(lz) > rad + rad * 2 / 3:
					continue
				var rim := absi(lx) >= rad - 1 or absi(lz) >= rad - 1 or absi(lx) + absi(lz) >= rad + rad * 2 / 3 - 2
				if y <= 1 or rim:
					if y == 7:
						c.put_g(lx, y, lz, st_g, 3 if float(pal.groups[st_g].size()) > 3 else 0)
					else:
						c.put_stone(lx, y, lz, st_g)
				elif y <= 5:
					c.put_g(lx, y, lz, wat_g, 1 if y == 5 and posmod(lx + lz, 4) == 0 else 0)

	# Front (+Z) stepped stone drinking plinth (asymmetric +Z!)
	c.box_stone(Vector3i(-4, -1, rad), Vector3i(4, 2, rad + 3), st_g)

	# Central carved stone pedestal (y=1..17) + upper tiered water bowl (y=16..19) + bronze spire (y=19..27)
	for y in range(1, 18):
		var hw := 3 if y <= 4 else 2
		for lz in range(-hw, hw + 1):
			for lx in range(-hw, hw + 1):
				if absi(lx) == hw and absi(lz) == hw and y > 4:
					continue
				c.put_stone(lx, y, lz, st_g)
	for y in range(16, 20):
		var br := 3 if y == 16 else 5
		for lz in range(-br, br + 1):
			for lx in range(-br, br + 1):
				if absi(lx) + absi(lz) <= br + 2:
					var rim := y >= 18 and (absi(lx) >= br - 1 or absi(lz) >= br - 1)
					if y <= 17 or rim:
						c.put_stone(lx, y, lz, st_g)
					else:
						c.put_g(lx, y, lz, wat_g, 1)
	c.box_g(Vector3i(-1, 19, -1), Vector3i(1, 23, 1), brs_g, 1)
	c.box_g(Vector3i(0, 24, 0), Vector3i(0, 27, 0), brs_g, 1)
	# 4 continuous 6-connected water jets arcing from bronze spire -> upper bowl -> main basin!
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		c.put_g(d.x * 2, 23, d.y * 2, wat_g, 1)
		c.put_g(d.x * 2, 22, d.y * 2, wat_g, 0)
		c.put_g(d.x * 3, 22, d.y * 3, wat_g, 1)
		for y in range(18, 22):
			c.put_g(d.x * 3, y, d.y * 3, wat_g, y % 2)
		# Overflow stream from upper bowl rim (dist=6) down to lower water pool (y=5..18)
		c.put_g(d.x * 5, 19, d.y * 5, wat_g, 1)
		c.put_g(d.x * 6, 19, d.y * 6, wat_g, 1)
		for y in range(5, 19):
			c.put_g(d.x * 6, y, d.y * 6, wat_g, y % 2)

	c.anchors[&"fountain"] = c.lp(0, 20, 0)
	c.use_points.append(c.lp(0, 0, rad + 6))
	return c.result(&"fountain_court")
