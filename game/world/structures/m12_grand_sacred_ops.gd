class_name M12GrandSacredOps
extends RefCounted
## The 18 reusable M12 Pack B Grand Civic, Seat, Infrastructure, Religious & Dark voxel builder operations
## (docs/STRUCTURES.md §11, docs/STYLE_RULES.md, docs/SCALE.md).
##
## Ops:
##   arena_tiered_seating, library_scroll_alcove, aqueduct_double_arch, citadel_star_bastion,
##   sanctuary_bell_dome, river_fort_watergate, stockade_corner_blockhouse, khan_ger_pavilion,
##   sky_altar_sundial, ancestor_stele_row, mystery_veil_curtain, twin_sanctuary_pillar,
##   holy_well_canopy, sky_burial_dakhma_ring, columbarium_urn_wall, leper_quarantine_bell,
##   necropolis_crypt_portal, anatomy_operating_ring
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above ground/floor.
##   - Every op accepts opts: {facing: Vector3i, materials: Dictionary, seed: int, ...}.
##   - Every op returns {op, origin, facing, bounds: AABB, min_p, max_p, use_points: Array, anchors: Dictionary, voxels: int}.
##   - Every solid voxel placed by every op is 6-connected to its grounded base (zero floating voxels).
##   - Cloth/banners/curtains/flags strictly use matte non-swaying, non-glowing groups (STYLE_RULES §3.4).
##   - Deterministic only: zero global RNG calls.

const OP_NAMES: Array[StringName] = [
	&"arena_tiered_seating",
	&"library_scroll_alcove",
	&"aqueduct_double_arch",
	&"citadel_star_bastion",
	&"sanctuary_bell_dome",
	&"river_fort_watergate",
	&"stockade_corner_blockhouse",
	&"khan_ger_pavilion",
	&"sky_altar_sundial",
	&"ancestor_stele_row",
	&"mystery_veil_curtain",
	&"twin_sanctuary_pillar",
	&"holy_well_canopy",
	&"sky_burial_dakhma_ring",
	&"columbarium_urn_wall",
	&"leper_quarantine_bell",
	&"necropolis_crypt_portal",
	&"anatomy_operating_ring",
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
		&"arena_tiered_seating": return arena_tiered_seating(vol, pal, origin, opts)
		&"library_scroll_alcove": return library_scroll_alcove(vol, pal, origin, opts)
		&"aqueduct_double_arch": return aqueduct_double_arch(vol, pal, origin, opts)
		&"citadel_star_bastion": return citadel_star_bastion(vol, pal, origin, opts)
		&"sanctuary_bell_dome": return sanctuary_bell_dome(vol, pal, origin, opts)
		&"river_fort_watergate": return river_fort_watergate(vol, pal, origin, opts)
		&"stockade_corner_blockhouse": return stockade_corner_blockhouse(vol, pal, origin, opts)
		&"khan_ger_pavilion": return khan_ger_pavilion(vol, pal, origin, opts)
		&"sky_altar_sundial": return sky_altar_sundial(vol, pal, origin, opts)
		&"ancestor_stele_row": return ancestor_stele_row(vol, pal, origin, opts)
		&"mystery_veil_curtain": return mystery_veil_curtain(vol, pal, origin, opts)
		&"twin_sanctuary_pillar": return twin_sanctuary_pillar(vol, pal, origin, opts)
		&"holy_well_canopy": return holy_well_canopy(vol, pal, origin, opts)
		&"sky_burial_dakhma_ring": return sky_burial_dakhma_ring(vol, pal, origin, opts)
		&"columbarium_urn_wall": return columbarium_urn_wall(vol, pal, origin, opts)
		&"leper_quarantine_bell": return leper_quarantine_bell(vol, pal, origin, opts)
		&"necropolis_crypt_portal": return necropolis_crypt_portal(vol, pal, origin, opts)
		&"anatomy_operating_ring": return anatomy_operating_ring(vol, pal, origin, opts)
		_:
			push_error("M12GrandSacredOps: unknown op %s" % op_name)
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
		seed_val = M12GrandSacredOps._safe_int(opts.get("seed", 1), 1)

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


# ===================================================================== 1. arena_tiered_seating

## Stepped Roman-style amphitheatre spectator seating bank rising away from the +Z arena floor,
## with front podium wall, 4 tiered masonry benches, central imperial loggia canopy, and rear arch piers.
static func arena_tiered_seating(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var cob_g := c.grp(&"cobble", [&"cobble", &"ashlar", &"stone"])
	var rib_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 22), 22), 12, 40)
	var tiers: int = clampi(_safe_int(opts.get("tiers", 4), 4), 2, 5)
	var with_loggia: bool = bool(opts.get("loggia", true))

	# Front arena podium wall facing +Z (lz = 6..8, y = -1..11) + moulded coping sill
	c.box_stone(Vector3i(-half_w, -1, 6), Vector3i(half_w, 10, 8), st_g)
	c.box_g(Vector3i(-half_w, 11, 6), Vector3i(half_w, 11, 9), st_g, 3)

	# Stepped spectator seating tiers stepping UP toward -Z (4 tiers, each depth 5, rise 5!)
	var top_y := 11
	var back_z := 6
	for t in tiers:
		var z1 := 5 - t * 5
		var z0 := z1 - 4
		var ty := 11 + t * 5
		c.box_stone(Vector3i(-half_w, -1, z0), Vector3i(half_w, ty - 1, z1), st_g)
		# Lighter seat coping along front bench edge of each tier
		c.box_g(Vector3i(-half_w, ty, z0 + 2), Vector3i(half_w, ty, z1), cob_g, 0)
		# Radial stone aisle steps near +/- (half_w - 4)
		for ax: int in [-half_w + 4, half_w - 4]:
			c.box_g(Vector3i(ax - 1, ty - 2, z1 - 1), Vector3i(ax + 1, ty - 2, z1), st_g, 3)
		top_y = ty
		back_z = z0

	# Rear monumental arched colonnade wall behind top seating tier (lz = back_z-3 .. back_z-1)
	var wall_top := top_y + 16
	c.box_stone(Vector3i(-half_w, -1, back_z - 3), Vector3i(half_w, wall_top, back_z - 1), st_g)
	c.box_g(Vector3i(-half_w - 1, wall_top + 1, back_z - 4), Vector3i(half_w + 1, wall_top + 2, back_z), st_g, 3)
	# Recessed arched blind arcades along outer -Z facade
	for lx in range(-half_w + 6, half_w - 5, 10):
		for y in range(top_y + 2, wall_top - 3):
			for dx in range(-2, 3):
				if y == wall_top - 4 and absi(dx) == 2:
					continue
				c.clear(lx + dx, y, back_z - 3)

	# Draped matte heraldic banner & imperial loggia shade canopy centered on front +Z podium (clear asymmetry!)
	for bx: int in [-half_w / 2, half_w / 2]:
		c.box_g(Vector3i(bx - 2, 3, 9), Vector3i(bx + 2, 10, 9), rib_g, 0)
		c.box_g(Vector3i(bx - 2, 10, 9), Vector3i(bx + 2, 10, 9), gold_g, 1)
	if with_loggia:
		# Central imperial box dais & twin banner-poles atop rear wall
		c.box_g(Vector3i(-5, 12, 6), Vector3i(5, 14, 8), rib_g, 0)
		c.box_g(Vector3i(-5, 14, 8), Vector3i(5, 14, 8), gold_g, 1)
		for sx: int in [-7, 7]:
			c.box_g(Vector3i(sx, wall_top + 2, back_z - 2), Vector3i(sx, wall_top + 12, back_z - 2), gold_g, 0)
			c.box_g(Vector3i(sx, wall_top + 7, back_z - 1), Vector3i(sx, wall_top + 11, back_z + 2), rib_g, 0)

	c.anchors[&"podium_center"] = c.lp(0, 12, 7)
	c.use_points.append(c.lp(0, 0, 13))
	return c.result(&"arena_tiered_seating")


# ===================================================================== 2. library_scroll_alcove

## Floor-to-ceiling vaulted stone-and-oak library scroll bay packed with linen scrolls & leather tomes,
## plus a projecting +Z carved scholar's lectern desk with open chronicle & warm candle sconce.
static func library_scroll_alcove(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"stone"])
	var book_g := c.grp(&"book", [&"book", &"rug", &"rpaint", &"dpaint"])
	var lin_g := c.grp(&"linen", [&"linen", &"canvas", &"chalk"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var lamp_g := c.grp(&"lamp", [&"lamp"])
	var h: int = clampi(_safe_int(opts.get("height", 36), 36), 28, 44)

	# Grounded oak bookcase shell (lx = -11..11, lz = -5..0, y = -1..h)
	c.box_t(Vector3i(-11, -1, -5), Vector3i(11, 2, 0), false, tim_g)
	c.box_t(Vector3i(-11, 0, -5), Vector3i(11, h, -4), false, plk_g)
	c.box_t(Vector3i(-11, 0, -5), Vector3i(-10, h, 1), true, tim_g)
	c.box_t(Vector3i(10, 0, -5), Vector3i(11, h, 1), true, tim_g)
	c.box_t(Vector3i(-1, 0, -5), Vector3i(1, h - 2, 0), true, tim_g)  # central mullion divider
	# Moulded top cornice overhanging +Z
	c.box_t(Vector3i(-12, h - 1, -5), Vector3i(12, h + 1, 2), false, tim_g)
	c.box_g(Vector3i(-10, h + 1, 2), Vector3i(10, h + 1, 2), brass_g, 1)

	# 4 packed tiers of leather tomes (left bay) & rolled parchment scroll cubbies (right bay)
	var shelf_ys := [8, 15, 22, 29]
	for si in shelf_ys.size():
		var sy: int = shelf_ys[si]
		if sy >= h - 3:
			break
		c.box_t(Vector3i(-10, sy, -3), Vector3i(10, sy, 0), false, plk_g)
		# Left bay: colourful standing bound volumes
		for lx in range(-9, -1):
			var bh := 3 + posmod(lx * 3 + si + c.seed_val, 3)
			var bg: StringName = book_g if posmod(lx + si, 3) != 0 else (&"dpaint" if pal.groups.has(&"dpaint") else tim_g)
			c.box_g(Vector3i(lx, sy - bh, -3), Vector3i(lx, sy - 1, -1), bg, posmod(lx + si, 2))
		# Right bay: cubby-stacked rolled linen parchment scrolls with brass end-caps
		for lx in range(2, 10, 2):
			c.box_g(Vector3i(lx, sy - 4, -3), Vector3i(lx + 1, sy - 2, -1), lin_g, posmod(lx + si, 2))
			c.put_g(lx, sy - 3, 0, brass_g, 1)

	# Projecting +Z Scholar's Angled Reading Lectern Desk (lx = -4..4, lz = 4..9, grounded y = -1..14)
	c.box_stone(Vector3i(-3, -1, 5), Vector3i(3, 1, 8), st_g)
	c.box_t(Vector3i(-2, 2, 6), Vector3i(2, 11, 7), true, tim_g)
	c.box_t(Vector3i(-5, 11, 5), Vector3i(5, 12, 9), false, plk_g)
	c.box_t(Vector3i(-5, 13, 5), Vector3i(5, 13, 7), false, plk_g)
	# Open illuminated chronicle parchment resting atop lectern + brass candle lamp on right corner
	c.box_g(Vector3i(-3, 13, 6), Vector3i(3, 14, 8), lin_g, 0)
	c.put_g(0, 14, 7, book_g, 0)
	c.box_g(Vector3i(4, 13, 6), Vector3i(4, 16, 6), brass_g, 1)
	c.put_g(4, 17, 6, lamp_g, 0)

	c.anchors[&"lamp"] = c.lp(4, 17, 6)
	c.use_points.append(c.lp(0, 0, 13))
	return c.result(&"library_scroll_alcove")


# ===================================================================== 3. aqueduct_double_arch

## Monumental Imperial two-tiered dressed-ashlar aqueduct bay: heavy lower piers & Masonry.voussoir arch,
## stringcourse cornice, twin upper arcade arches, +Z projecting buttress spurs, and flowing dwater channel!
static func aqueduct_double_arch(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 24), 24), 16, 36)
	var lower_h: int = clampi(_safe_int(opts.get("lower_h", 32), 32), 24, 40)
	var upper_h: int = clampi(_safe_int(opts.get("upper_h", 20), 20), 14, 26)
	var hd := 6  # aqueduct thickness = 13 vox (-6..+6)

	# Heavy grounded end piers (lx = -half_w .. -half_w+7 and half_w-7 .. half_w)
	var pw := 7
	var arch_half := half_w - pw
	c.box_stone(Vector3i(-half_w, -2, -hd), Vector3i(-arch_half, lower_h + 4, hd), st_g)
	c.box_stone(Vector3i(arch_half, -2, -hd), Vector3i(half_w, lower_h + 4, hd), st_g)
	# Projecting tapered cutwater buttress spurs strictly on +Z upstream face (unmistakable asymmetry!)
	for px: int in [-half_w + 3, half_w - 3]:
		c.box_stone(Vector3i(px - 2, -2, hd + 1), Vector3i(px + 2, lower_h - 4, hd + 4), st_g)
		c.box_stone(Vector3i(px - 1, -2, hd + 5), Vector3i(px + 1, lower_h - 10, hd + 6), st_g)

	# Lower Grand Masonry.voussoir Arch spanning [-arch_half .. +arch_half] (crown at y = lower_h + 2)
	var arch_cy := lower_h - arch_half
	for y in range(maxi(12, arch_cy), lower_h + 5):
		for lx in range(-arch_half, arch_half + 1):
			var dy := float(y - arch_cy)
			var dx := float(lx)
			var dist := sqrt(dx * dx + dy * dy)
			if dist >= float(arch_half) - 0.35:
				var is_ring := dist <= float(arch_half) + 2.8
				for lz in range(-hd, hd + 1):
					if is_ring and pal.groups.has(&"mortar"):
						var ang := atan2(dy, dx)
						c.put(lx, y, lz, Masonry.voussoir(pal, ang, dist - float(arch_half)))
					else:
						c.put_stone(lx, y, lz, st_g)
	# Lower moulded stringcourse cornice ledge (y = lower_h + 4 .. lower_h + 5)
	c.box_g(Vector3i(-half_w - 1, lower_h + 4, -hd - 1), Vector3i(half_w + 1, lower_h + 5, hd + 2), st_g, 3)

	# Upper Arcade Tier: 3 slim piers carrying twin smaller arched spans (y = lower_h + 6 .. top_y)
	var u_base := lower_h + 6
	var u_top := u_base + upper_h
	var uhd := hd - 1
	var mid_pw := 3
	c.box_stone(Vector3i(-half_w, u_base, -uhd), Vector3i(-half_w + 5, u_top, uhd), st_g)
	c.box_stone(Vector3i(-mid_pw, u_base, -uhd), Vector3i(mid_pw, u_top, uhd), st_g)
	c.box_stone(Vector3i(half_w - 5, u_base, -uhd), Vector3i(half_w, u_top, uhd), st_g)
	for sub_cx: int in [-half_w / 2, half_w / 2]:
		var sr := maxi(4, half_w / 2 - 5)
		var scy := u_top - sr - 1
		for y in range(maxi(u_base, scy), u_top + 2):
			for dx in range(-sr - 2, sr + 3):
				var lx := sub_cx + dx
				if lx < -half_w or lx > half_w:
					continue
				var dist := sqrt(float(dx * dx + (y - scy) * (y - scy)))
				if dist >= float(sr) - 0.35:
					for lz in range(-uhd, uhd + 1):
						c.put_stone(lx, y, lz, st_g)

	# Top Aqueduct Specus Stone Water Channel & Shimmering Flowing dwater! (y = u_top + 2 .. u_top + 8)
	c.box_g(Vector3i(-half_w - 1, u_top + 2, -uhd - 1), Vector3i(half_w + 1, u_top + 3, uhd + 1), st_g, 3)
	c.box_stone(Vector3i(-half_w, u_top + 4, -uhd), Vector3i(half_w, u_top + 8, -uhd + 1), st_g)
	c.box_stone(Vector3i(-half_w, u_top + 4, uhd - 1), Vector3i(half_w, u_top + 8, uhd), st_g)
	c.box_g(Vector3i(-half_w, u_top + 4, -uhd + 2), Vector3i(half_w, u_top + 6, uhd - 2), wat_g, -1)

	c.anchors[&"channel_top"] = c.lp(0, u_top + 7, 0)
	c.anchors[&"arch_center"] = c.lp(0, 0, 0)
	c.use_points.append(c.lp(0, 0, hd + 8))
	return c.result(&"aqueduct_double_arch")


# ===================================================================== 4. citadel_star_bastion

## Angled polygonal fortress star-bastion spur projecting sharply along +Z with battered stone glacis,
## projecting horizontal cordon belt, crenellated artillery parapet, and apex watch echauguette turret!
static func citadel_star_bastion(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var cob_g := c.grp(&"cobble", [&"cobble", &"ashlar"])
	var roof_g := c.grp(&"roof", [&"slate", &"tile", &"shingle"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var h: int = clampi(_safe_int(opts.get("height", 34), 34), 24, 52)
	var rad: int = clampi(_safe_int(opts.get("radius", 16), 16), 12, 22)

	# Polygonal diamond/arrowhead star-bastion body: flat base at lz = -rad/2, sharp prow at lz = +rad+4!
	for y in range(-2, h + 1):
		var batter := maxi(0, (12 - y) / 4)  # flared battered masonry glacis near ground
		var r_cur := rad + batter
		for lz in range(-rad / 2, r_cur + 5):
			# Width narrows cleanly toward sharp +Z bastion salient!
			var max_x := r_cur if lz <= 2 else maxi(0, r_cur - (lz - 2) * r_cur / (r_cur + 3))
			for lx in range(-max_x, max_x + 1):
				var is_cordon := y == h - 6 and (absi(lx) >= max_x - 1 or lz >= r_cur + 2)
				if is_cordon:
					c.put_g(lx, y, lz, st_g, 3)
				elif y == h:
					c.put_g(lx, y, lz, cob_g, -1)
				else:
					c.put_stone(lx, y, lz, st_g)

	# Thick Crenellated Artillery Parapet & Splayed Embrasures ringing bastion faces (y = h+1 .. h+9)
	for lz in range(-rad / 2, rad + 5):
		var max_x := rad if lz <= 2 else maxi(0, rad - (lz - 2) * rad / (rad + 3))
		for lx in range(-max_x, max_x + 1):
			var on_edge := absi(lx) >= max_x - 2 or lz >= rad + 1
			if not on_edge:
				continue
			var embrasure := (lz >= 4 and lz <= 8 and absi(lx) >= max_x - 2)
			var mh := 4 if embrasure else (9 if posmod(lx + lz, 6) < 4 else 6)
			c.box_stone(Vector3i(lx, h + 1, lz), Vector3i(lx, h + mh, lz), st_g)
			c.put_g(lx, h + mh + 1, lz, st_g, 3)

	# Corbelled Polygonal Watch Echauguette Turret perched at +Z salient apex (lz = rad - 1, y = h .. h + 28)!
	var ez := rad - 1
	for dy in range(0, 18):
		var er := 3 if dy < 3 else 4
		for dz in range(-er, er + 1):
			for dx in range(-er, er + 1):
				if dx * dx + dz * dz <= er * er + 1:
					var slit := dy >= 9 and dy <= 14 and dx == 0 and dz >= er - 1
					if not slit:
						c.put_stone(dx, h + dy, ez + dz, st_g)
	# Conical turret cap + golden finial
	for dy in range(0, 10):
		var cr := maxi(0, 5 - dy / 2)
		for dz in range(-cr, cr + 1):
			for dx in range(-cr, cr + 1):
				if dx * dx + dz * dz <= cr * cr + 1:
					c.put_g(dx, h + 18 + dy, ez + dz, roof_g, dy % 2)
	c.box_g(Vector3i(0, h + 28, ez), Vector3i(0, h + 31, ez), gold_g, 1)

	c.anchors[&"deck"] = c.lp(0, h + 1, 0)
	c.anchors[&"apex"] = c.lp(0, h + 31, ez)
	c.use_points.append(c.lp(0, 0, rad + 10))
	return c.result(&"citadel_star_bastion")


# ===================================================================== 5. sanctuary_bell_dome

## Monumental octagonal theocratic sanctuary drum with open arched belfry bays, hung bronze bell,
## ribbed verdigris-copper & gold cupola dome, and projecting +Z sacred gable-cross pediment!
static func sanctuary_bell_dome(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"granite"])
	var dome_g := c.grp(&"copper", [&"copper", &"slate", &"tile"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var rib_g := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var rad: int = clampi(_safe_int(opts.get("radius", 15), 15), 10, 22)
	var drum_h: int = clampi(_safe_int(opts.get("drum_h", 28), 28), 20, 38)

	# Grounded octagonal sanctuary drum with recessed arched belfry openings on 4 cardinal faces
	for y in range(-1, drum_h + 1):
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				var oct := maxi(absi(lx), absi(lz)) <= rad and absi(lx) + absi(lz) <= rad + rad / 2
				if not oct:
					continue
				var edge := maxi(absi(lx), absi(lz)) >= rad - 2 or absi(lx) + absi(lz) >= rad + rad / 2 - 2
				var in_arch := y >= 10 and y <= drum_h - 5 and ((absi(lx) <= 4 and absi(lz) >= rad - 3) or (absi(lz) <= 4 and absi(lx) >= rad - 3))
				if y <= 3 or y >= drum_h - 2:
					c.put_stone(lx, y, lz, st_g)
				elif edge and not in_arch:
					c.put_stone(lx, y, lz, st_g)

	# Moulded cornice ring & +Z projecting sacred pediment gable + banner (clear facing asymmetry!)
	for lz in range(-rad - 1, rad + 2):
		for lx in range(-rad - 1, rad + 2):
			if maxi(absi(lx), absi(lz)) <= rad + 1 and absi(lx) + absi(lz) <= rad + rad / 2 + 1:
				c.put_g(lx, drum_h + 1, lz, st_g, 3)
	for step in 8:
		var hw := 8 - step
		c.box_stone(Vector3i(-hw, drum_h + 2 + step, rad - 1), Vector3i(hw, drum_h + 2 + step, rad + 2), st_g)
	c.box_g(Vector3i(-2, 4, rad + 1), Vector3i(2, 11, rad + 1), rib_g, 0)
	c.box_g(Vector3i(-2, 11, rad + 1), Vector3i(2, 11, rad + 1), gold_g, 1)

	# Suspended Bronze Sanctuary Bell hung strictly 6-connected from drum ceiling slab!
	c.box_g(Vector3i(-1, drum_h - 6, -1), Vector3i(1, drum_h - 1, 1), c.grp(&"iron", [&"iron"]), 0)
	for dy in range(0, 9):
		var br := 2 if dy < 3 else (3 if dy < 7 else 4)
		c.box_g(Vector3i(-br, drum_h - 7 - dy, -br), Vector3i(br, drum_h - 7 - dy, br), brass_g, 1 if dy >= 7 else 0)

	# Ribbed Verdigris-Copper & Gold Sanctuary Dome (y = drum_h + 2 .. drum_h + dome_h)
	var dome_h := maxi(14, rad + 2)
	for dy in range(0, dome_h + 1):
		var t := float(dy) / float(dome_h)
		var dr := maxi(2, roundi(float(rad) * sqrt(maxf(0.0, 1.0 - t * t))))
		for lz in range(-dr, dr + 1):
			for lx in range(-dr, dr + 1):
				if lx * lx + lz * lz <= dr * dr + 2:
					var rib := absi(lx) <= 1 or absi(lz) <= 1 or absi(absi(lx) - absi(lz)) <= 1
					c.put_g(lx, drum_h + 2 + dy, lz, gold_g if rib else dome_g, 1 if not rib else 0)

	# Golden Orb & Sacred Finial Spire atop dome crown
	var top_y := drum_h + 2 + dome_h
	c.box_g(Vector3i(-2, top_y + 1, -2), Vector3i(2, top_y + 3, 2), gold_g, 1)
	c.box_g(Vector3i(0, top_y + 4, 0), Vector3i(0, top_y + 12, 0), gold_g, 1)
	c.box_g(Vector3i(-3, top_y + 8, 0), Vector3i(3, top_y + 9, 0), gold_g, 1)

	c.anchors[&"bell"] = c.lp(0, drum_h - 10, 0)
	c.anchors[&"apex"] = c.lp(0, top_y + 12, 0)
	c.use_points.append(c.lp(0, 0, rad + 6))
	return c.result(&"sanctuary_bell_dome")


# ===================================================================== 6. river_fort_watergate

## Heavy fortified stone river watergate spanning a flowing dwater culvert: twin battered river piers,
## Masonry.voussoir arch, raised iron-spiked water portcullis, timber chain-boom drum (+X), and iron boom chain!
static func river_fort_watergate(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var iron_g := c.grp(&"iron", [&"iron", &"lead"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var half_span: int = clampi(_safe_int(opts.get("half_span", 11), 11), 8, 16)
	var clear_h: int = clampi(_safe_int(opts.get("clear_h", 26), 26), 20, 36)
	var hd := 6
	var outer_w := half_span + 8

	# Flowing river channel culvert floor (y = -2..-1)
	c.box_stone(Vector3i(-outer_w, -3, -hd - 2), Vector3i(outer_w, -3, hd + 2), st_g)
	c.box_g(Vector3i(-half_span, -2, -hd - 3), Vector3i(half_span, -1, hd + 3), wat_g, -1)

	# Heavy flanking river gate piers + +Z pointed stone cutwaters (clear facing asymmetry!)
	c.box_stone(Vector3i(-outer_w, -3, -hd), Vector3i(-half_span - 1, clear_h + 14, hd), st_g)
	c.box_stone(Vector3i(half_span + 1, -3, -hd), Vector3i(outer_w, clear_h + 14, hd), st_g)
	for sx: int in [-half_span - 4, half_span + 4]:
		c.box_stone(Vector3i(sx - 2, -3, hd + 1), Vector3i(sx + 2, clear_h - 4, hd + 3), st_g)
		c.box_stone(Vector3i(sx - 1, -3, hd + 4), Vector3i(sx + 1, clear_h - 8, hd + 5), st_g)

	# Upper stone watergate bridge & crenellated parapet spanning river (y = clear_h .. clear_h + 16)
	c.box_stone(Vector3i(-outer_w, clear_h, -hd), Vector3i(outer_w, clear_h + 10, hd), st_g)
	for lx in range(-outer_w, outer_w + 1):
		var mer := posmod(lx + outer_w, 8) < 5
		c.box_stone(Vector3i(lx, clear_h + 11, hd - 2), Vector3i(lx, clear_h + (16 if mer else 12), hd), st_g)

	# Proud Masonry.voussoir watergate arch ring + keystone on +Z river approach
	for y in range(clear_h - 4, clear_h + 7):
		for lx in range(-half_span - 2, half_span + 3):
			var d := sqrt(float(lx * lx) / float(maxi(1, (half_span + 1) * (half_span + 1))) + float((y - (clear_h - 3)) * (y - (clear_h - 3))) / 64.0)
			if d >= 0.78 and d <= 1.24:
				var ang := atan2(float(y - (clear_h - 3)), float(lx))
				var id := Masonry.voussoir(pal, ang, d * 3.0) if pal.groups.has(&"mortar") else c.stone(c.lp(lx, y, hd + 1), st_g)
				c.put(lx, y, hd + 1, id)
	c.box_g(Vector3i(-2, clear_h + 3, hd + 1), Vector3i(2, clear_h + 7, hd + 2), st_g, 3)

	# Raised spiked iron water-portcullis tucked under arch (y = clear_h - 6 .. clear_h + 1)
	for lx in range(-half_span + 1, half_span, 3):
		c.box_g(Vector3i(lx, clear_h - 5, 0), Vector3i(lx, clear_h + 1, 0), iron_g, 1)
	c.box_g(Vector3i(-half_span, clear_h - 2, 0), Vector3i(half_span, clear_h - 2, 0), iron_g, 0)

	# Suspended River Chain-Boom & East-Pier Timber Capstan Winch Drum (6-connected across channel at y = 2..4!)
	c.box_t(Vector3i(half_span + 2, clear_h + 11, -3), Vector3i(half_span + 7, clear_h + 18, 3), true, tim_g)
	c.box_g(Vector3i(half_span + 1, clear_h + 14, -1), Vector3i(half_span + 8, clear_h + 16, 1), iron_g, 1)
	for lx in range(-half_span - 1, half_span + 2):
		var sag := 1 if absi(lx) <= half_span / 2 else 2
		c.put_g(lx, sag, hd + 1, iron_g, 0)
		c.put_g(lx, sag - 1, hd + 1, tim_g, 0)  # floating timber boom log bound in iron chain
	# Connect boom ends solidly into both cutwater piers!
	c.box_g(Vector3i(-half_span - 2, 0, hd + 1), Vector3i(-half_span - 1, 3, hd + 1), iron_g, 0)
	c.box_g(Vector3i(half_span + 1, 0, hd + 1), Vector3i(half_span + 2, 3, hd + 1), iron_g, 0)

	c.anchors[&"deck_top"] = c.lp(0, clear_h + 11, 0)
	c.use_points.append(c.lp(0, 0, hd + 9))
	return c.result(&"river_fort_watergate")


# ===================================================================== 7. stockade_corner_blockhouse

## Two-storey colonial frontier timber corner blockhouse: squared-log base, corbelled overhanging
## jettied upper firing gallery with loophole slits, +Z lookout bay, pyramidal shingle roof & flagpole!
static func stockade_corner_blockhouse(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])
	var st_g := c.grp(&"stone", [&"cobble", &"ashlar", &"stone"])
	var roof_g := c.grp(&"roof", [&"shingle", &"slate", &"tile"])
	var rib_g := c.grp(&"ribbon", [&"rpaint", &"rug", &"dpaint"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var base_r: int = clampi(_safe_int(opts.get("radius", 10), 10), 7, 13)
	var up_r := base_r + 3

	# Grounded stone footing & squared-log lower storey (y = -2..24)
	c.box_stone(Vector3i(-base_r - 1, -2, -base_r - 1), Vector3i(base_r + 1, 2, base_r + 1), st_g)
	for y in range(3, 25):
		var notch := posmod(y, 3) == 0
		var r_ext := base_r + (1 if notch else 0)
		c.box_t(Vector3i(-r_ext, y, -base_r), Vector3i(r_ext, y, -base_r + 1), false, tim_g)
		c.box_t(Vector3i(-r_ext, y, base_r - 1), Vector3i(r_ext, y, base_r), false, tim_g)
		c.box_t(Vector3i(-base_r, y, -r_ext), Vector3i(-base_r + 1, y, r_ext), false, tim_g)
		c.box_t(Vector3i(base_r - 1, y, -r_ext), Vector3i(base_r, y, r_ext), false, tim_g)
	# Narrow ground-level planked timber door on -Z (rear fort entry)
	c.box_t(Vector3i(-3, 3, -base_r), Vector3i(3, 18, -base_r + 1), true, plk_g)

	# Heavy Corbelled Jetty Brackets & Overhanging Upper Firing Gallery (y = 22..44, +/- up_r)
	for step in 3:
		var sr := base_r + 1 + step
		c.box_t(Vector3i(-sr, 22 + step, -sr), Vector3i(sr, 22 + step, sr), false, tim_g)
	c.box_t(Vector3i(-up_r, 25, -up_r), Vector3i(up_r, 44, -up_r + 1), false, tim_g)
	c.box_t(Vector3i(-up_r, 25, up_r - 1), Vector3i(up_r, 44, up_r), false, tim_g)
	c.box_t(Vector3i(-up_r, 25, -up_r), Vector3i(-up_r + 1, 44, up_r), false, tim_g)
	c.box_t(Vector3i(up_r - 1, 25, -up_r), Vector3i(up_r, 44, up_r), false, tim_g)
	# Defensive musket/arrow firing loopholes on all 4 upper gallery walls
	for sx: int in [-up_r / 2, 0, up_r / 2]:
		c.clear(sx, 33, up_r); c.clear(sx, 34, up_r); c.clear(sx, 33, up_r - 1); c.clear(sx, 34, up_r - 1)
		c.clear(sx, 33, -up_r); c.clear(sx, 34, -up_r); c.clear(sx, 33, -up_r + 1); c.clear(sx, 34, -up_r + 1)
		c.clear(up_r, 33, sx); c.clear(up_r, 34, sx); c.clear(up_r - 1, 33, sx); c.clear(up_r - 1, 34, sx)
		c.clear(-up_r, 33, sx); c.clear(-up_r, 34, sx); c.clear(-up_r + 1, 33, sx); c.clear(-up_r + 1, 34, sx)

	# Projecting +Z timber lookout bay & shuttered firing visor (unmistakable facing asymmetry!)
	c.box_t(Vector3i(-4, 25, up_r + 1), Vector3i(4, 38, up_r + 3), false, plk_g)
	c.clear(0, 32, up_r + 3); c.clear(0, 33, up_r + 3)

	# Steep Pyramidal Shingle Roof (y = 45..58) + Frontier Flagpole & Colonial Pennant (y = 59..68)
	var roof_steps := up_r + 2
	for s in range(0, roof_steps + 1):
		var rr := up_r + 2 - s
		var ry := 45 + s
		if rr < 0 or ry > 60:
			break
		c.box_g(Vector3i(-rr, ry, -rr), Vector3i(rr, ry, rr), roof_g, s % 2)
	var peak_y := mini(60, 45 + roof_steps)
	c.box_t(Vector3i(0, peak_y, 0), Vector3i(0, peak_y + 10, 0), true, tim_g)
	c.put_g(0, peak_y + 11, 0, gold_g, 1)
	c.box_g(Vector3i(0, peak_y + 6, 1), Vector3i(0, peak_y + 9, 6), rib_g, 0)
	c.put_g(0, peak_y + 7, 3, gold_g, 1)

	c.anchors[&"roof_peak"] = c.lp(0, peak_y + 11, 0)
	c.use_points.append(c.lp(0, 0, up_r + 7))
	return c.result(&"stockade_corner_blockhouse")


# ===================================================================== 8. khan_ger_pavilion

## Grand steppe royal felt ger/yurt pavilion: circular latticed felt walls, ornate painted red-and-gold
## ceremonial +Z doorway frame, ribbed conical felt roof rising to a crown smoke-ring (toono), and flanking banner lances!
static func khan_ger_pavilion(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var felt_g := c.grp(&"linen", [&"linen", &"canvas", &"whitewash"])
	var trim_g := c.grp(&"ribbon", [&"rpaint", &"rug", &"dpaint"])
	var tim_g := c.grp(&"timber", [&"oak", &"wood"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var rug_g := c.grp(&"rug", [&"rug", &"rpaint", &"canvas"])
	var rad: int = clampi(_safe_int(opts.get("radius", 20), 20), 12, 32)
	var wall_h: int = clampi(_safe_int(opts.get("wall_h", 24), 24), 16, 40)
	var roof_h: int = clampi(_safe_int(opts.get("roof_h", 20), 20), 12, 28)
	var open_door: bool = bool(opts.get("open_door", true))
	var door_hw: int = clampi(_safe_int(opts.get("door_hw", 8), 8), 5, 11)
	var door_h: int = mini(wall_h + 12, clampi(_safe_int(opts.get("door_h", 34), 34), 20, 38))

	# Circular carpeted felt pavilion floor (y = -1) & cylindrical felt trellis wall (y = 0..wall_h)
	for lz in range(-rad, rad + 1):
		for lx in range(-rad, rad + 1):
			var d := sqrt(float(lx * lx + lz * lz))
			if d <= float(rad) + 0.35:
				var rim := d >= float(rad) - 2.2
				c.put_g(lx, -1, lz, tim_g if rim else (rug_g if d <= float(rad) * 0.65 else felt_g), 0 if rim else -1)
				if rim:
					for y in range(0, wall_h + 1):
						var in_door := open_door and lz > 0 and absi(lx) <= door_hw and y < door_h
						if in_door:
							continue
						var band := y == 3 or y == wall_h - 3 or y == wall_h
						var lattice := posmod(lx + lz + y, 7) == 0 and y < wall_h - 4
						var gn: StringName = trim_g if band else (gold_g if (y == wall_h - 2 and posmod(lx + lz, 4) == 0) else (tim_g if lattice else felt_g))
						c.put_g(lx, y, lz, gn, 0 if band else -1)

	# Ribbed Conical Felt Roof sloping inward from wall_h to crown smoke-ring toono (y = wall_h .. wall_h + roof_h)!
	var prev_r := rad + 1
	for dy in range(0, roof_h + 1):
		var t := float(dy) / float(maxi(1, roof_h))
		var cr := maxi(4, roundi(lerpf(float(rad + 1), 4.0, t)))
		var inner_cr := mini(cr - 2, prev_r - 3)
		for lz in range(-cr, cr + 1):
			for lx in range(-cr, cr + 1):
				var d := sqrt(float(lx * lx + lz * lz))
				if d <= float(cr) + 0.45 and d >= float(maxi(0, inner_cr)) - 0.55:
					var rib := absi(lx) <= 1 or absi(lz) <= 1 or absi(absi(lx) - absi(lz)) <= 1
					var ring := dy == 0 or dy == roof_h / 2 or dy == roof_h
					var gn: StringName = trim_g if (ring or rib) else felt_g
					c.put_g(lx, wall_h + dy, lz, gn, 0 if (ring or rib) else -1)
		prev_r = cr

	# Crown Timber Smoke-Ring (Toono) & Golden Steppe Spire Finial (y = wall_h + roof_h .. +7)
	var ty := wall_h + roof_h
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dz * dz
			if d2 <= 28:
				var ring := d2 >= 12
				c.box_g(Vector3i(dx, ty, dz), Vector3i(dx, ty + (3 if ring else 1), dz), gold_g if ring else trim_g, 1 if ring else 0)
	c.box_g(Vector3i(0, ty + 2, 0), Vector3i(0, ty + 7, 0), gold_g, 1)

	# Ornate Painted Red-and-Gold Ceremonial Entrance Porch Frame on +Z (lz = rad - 2 .. rad + 3 -> clear asymmetry!)
	var dtop := mini(wall_h + 6, door_h)
	c.box_g(Vector3i(-door_hw - 3, -1, rad - 2), Vector3i(-door_hw - 1, dtop + 3, rad + 3), trim_g, 0)
	c.box_g(Vector3i(door_hw + 1, -1, rad - 2), Vector3i(door_hw + 3, dtop + 3, rad + 3), trim_g, 0)
	c.box_g(Vector3i(-door_hw - 4, dtop, rad - 2), Vector3i(door_hw + 4, dtop + 4, rad + 4), trim_g, 0)
	c.box_g(Vector3i(-door_hw - 2, dtop + 2, rad + 4), Vector3i(door_hw + 2, dtop + 2, rad + 4), gold_g, 1)
	if open_door:
		for y in range(0, dtop):
			for lz in range(rad - 5, rad + 5):
				for lx in range(-door_hw, door_hw + 1):
					c.clear(lx, y, lz)

	# Twin flanking Steppe Horse-Tail Banner Lances outside +Z entrance!
	for sx: int in [-door_hw - 5, door_hw + 5]:
		c.box_t(Vector3i(sx, -1, rad + 4), Vector3i(sx, wall_h + 12, rad + 4), true, tim_g)
		c.put_g(sx, wall_h + 13, rad + 4, gold_g, 1)
		c.box_g(Vector3i(sx, wall_h + 4, rad + 5), Vector3i(sx, wall_h + 11, rad + 7), trim_g, 0)

	c.anchors[&"hearth"] = c.lp(0, 0, 0)
	c.anchors[&"door"] = c.lp(0, 0, rad + 1)
	c.use_points.append(c.lp(0, 0, rad + 8))
	return c.result(&"khan_ger_pavilion")


# ===================================================================== 9. sky_altar_sundial

## Hilltop astronomical sanctuary sundial: stepped octagonal stone plinth inlaid with brass compass spokes,
## soaring angled bronze-and-stone triangular gnomon blade pointing +Z, and solstice foresight obelisk!
static func sky_altar_sundial(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"cstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var chalk_g := c.grp(&"chalk", [&"chalk", &"whitewash", &"linen"])
	var rad: int = clampi(_safe_int(opts.get("radius", 14), 14), 10, 20)

	# Two-tier grounded octagonal stone astronomical dial dais (y = -1..7)
	for tier in 2:
		var tr := rad if tier == 0 else rad - 3
		var y0 := -1 if tier == 0 else 4
		var y1 := 3 if tier == 0 else 7
		for y in range(y0, y1 + 1):
			for lz in range(-tr, tr + 1):
				for lx in range(-tr, tr + 1):
					if maxi(absi(lx), absi(lz)) <= tr and absi(lx) + absi(lz) <= tr + tr / 2:
						var is_top := tier == 1 and y == y1
						var spoke := is_top and (absi(lx) == 0 or absi(lz) == 0 or absi(absi(lx) - absi(lz)) == 0)
						var rim := is_top and (maxi(absi(lx), absi(lz)) == tr or absi(lx) + absi(lz) == tr + tr / 2)
						if spoke:
							c.put_g(lx, y, lz, brass_g, 1)
						elif rim:
							c.put_g(lx, y, lz, chalk_g, 0)
						else:
							c.put_stone(lx, y, lz, st_g)

	# Tall Angled Astronomical Triangular Gnomon Blade sweeping upward toward +Z (strictly 6-connected!)
	for dy in range(0, 26):
		var wy := 8 + dy
		var z_back := -7 + (dy * 12) / 25
		var z_front := 7 - (dy * 1) / 8
		if z_back > z_front:
			break
		for lz in range(z_back, z_front + 1):
			var edge := lz == z_back or lz == z_front or dy == 25
			c.put_g(0, wy, lz, gold_g if edge else brass_g, 1 if edge else 0)
			if dy < 14 and lz >= z_back + 1 and lz <= z_front - 1:
				c.put_stone(-1, wy, lz, st_g)
				c.put_stone(1, wy, lz, st_g)
	# Solar brass ring crowning gnomon tip
	c.box_g(Vector3i(-1, 33, 4), Vector3i(1, 35, 6), gold_g, 1)

	# Carved +Z Solstice Foresight Alignment Obelisk Marker (lz = rad + 3 -> strong +Z asymmetry!)
	c.box_stone(Vector3i(-2, -1, rad + 1), Vector3i(2, 16, rad + 5), st_g)
	c.box_g(Vector3i(-1, 17, rad + 2), Vector3i(1, 20, rad + 4), gold_g, 1)
	c.put_g(0, 11, rad + 5, chalk_g, 0)

	c.anchors[&"gnomon_tip"] = c.lp(0, 35, 5)
	c.use_points.append(c.lp(0, 0, rad + 8))
	return c.result(&"sky_altar_sundial")


# ===================================================================== 10. ancestor_stele_row

## Trio of carved lineage memorial stone stelae on a stepped ashlar dais with inscribed chalk name glyphs
## on +Z faces, timber canopy eaves, stone offering shelf, and glowing bronze incense brazier!
static func ancestor_stele_row(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"cstone"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var roof_g := c.grp(&"roof", [&"tile", &"slate", &"shingle"])
	var chalk_g := c.grp(&"chalk", [&"chalk", &"whitewash", &"linen"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var emb_g := c.grp(&"ember", [&"ember", &"lamp"])

	# Grounded stepped ashlar stele plinth & +Z offering shelf (lx = -18..18, lz = -5..7, y = -1..4)
	c.box_stone(Vector3i(-18, -1, -5), Vector3i(18, 2, 7), st_g)
	c.box_stone(Vector3i(-16, 3, -4), Vector3i(16, 4, 2), st_g)
	c.box_g(Vector3i(-14, 3, 3), Vector3i(14, 4, 6), st_g, 3)  # offering ledge on +Z

	# Three tall inscribed memorial name-stelae (center grand stele + flanking ancestral stelae)
	var stelae := [[-11, 28, 3], [0, 34, 4], [11, 28, 3]]
	for s: Array in stelae:
		var sx: int = s[0]
		var sh: int = s[1]
		var sw: int = s[2]
		c.box_stone(Vector3i(sx - sw, 5, -3), Vector3i(sx + sw, sh, 1), st_g)
		# Tapered carved crest cap
		c.box_g(Vector3i(sx - sw + 1, sh + 1, -2), Vector3i(sx + sw - 1, sh + 3, 0), st_g, 3)
		# Carved horizontal chalk lineage name inscriptions on +Z face (clear facing asymmetry!)
		for gy in range(10, sh - 3, 4):
			c.box_g(Vector3i(sx - sw + 1, gy, 1), Vector3i(sx + sw - 1, gy, 1), chalk_g, 0)
			if posmod(gy + sx, 8) == 0:
				c.put_g(sx, gy, 1, brass_g, 1)

	# Sheltering Carved Timber Eave Canopy spanning all 3 stelae (grounded by rear & side posts!)
	for px: int in [-16, 16]:
		c.box_t(Vector3i(px, 5, -4), Vector3i(px + (1 if px < 0 else -1), 38, -3), true, tim_g)
		c.box_t(Vector3i(px, 5, 1), Vector3i(px + (1 if px < 0 else -1), 38, 2), true, tim_g)
	c.box_t(Vector3i(-17, 37, -5), Vector3i(17, 38, 3), false, tim_g)
	for step in 5:
		c.box_g(Vector3i(-18 + step, 39 + step, -6 + step), Vector3i(18 - step, 39 + step, 4 - step), roof_g, step % 2)
	c.box_g(Vector3i(-14, 44, -1), Vector3i(14, 44, -1), brass_g, 1)

	# Glowing Bronze Ancestor Incense Brazier centered on +Z offering shelf (0, 5..10, 5)
	c.box_g(Vector3i(-2, 5, 3), Vector3i(2, 8, 7), brass_g, 0)
	c.box_g(Vector3i(-1, 8, 4), Vector3i(1, 9, 6), emb_g, 0)

	c.anchors[&"light"] = {pos = c.lp(0, 11, 5), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"ancestor_stele_row")


# ===================================================================== 11. mystery_veil_curtain

## Fluted dark-stone mystery sanctuary portal framed by twin columns, carved architrave, parted matte
## crimson-and-indigo layered ritual curtains (leaving wide walkable opening!), and hanging +Z cold lantern!
static func mystery_veil_curtain(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"dstone", &"ashlar"])
	var veil_a := c.grp(&"ribbon", [&"rug", &"rpaint", &"canvas"])
	var veil_b := c.grp(&"dpaint", [&"dpaint", &"rag", &"tunic"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var cold_g := c.grp(&"coldlamp", [&"coldlamp", &"lamp"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 14), 14), 10, 20)
	var clear_h: int = clampi(_safe_int(opts.get("clear_h", 36), 36), 34, 44)

	# Twin grounded fluted sanctuary columns at +/- half_w (leaves lx = -(half_w-4)..+(half_w-4) walkable!)
	for sx: int in [-half_w, half_w]:
		c.box_stone(Vector3i(sx - 2, -1, -2), Vector3i(sx + 2, 3, 2), st_g)
		c.box_stone(Vector3i(sx - 1, 4, -2), Vector3i(sx + 1, clear_h + 2, 2), st_g)
		c.box_stone(Vector3i(sx - 2, 4, -1), Vector3i(sx + 2, clear_h + 2, 1), st_g)
		c.box_g(Vector3i(sx - 2, clear_h + 1, -2), Vector3i(sx + 2, clear_h + 2, 2), gold_g, 0)

	# Continuous carved sanctuary architrave lintel & gilded veil rod (y = clear_h + 3 .. clear_h + 8)
	c.box_stone(Vector3i(-half_w - 3, clear_h + 3, -2), Vector3i(half_w + 3, clear_h + 7, 2), st_g)
	c.box_g(Vector3i(-half_w - 2, clear_h + 2, 2), Vector3i(half_w + 2, clear_h + 2, 2), gold_g, 1)

	# Parted heavy matte velvet ritual drapes hanging cleanly beside columns (100% 6-connected, keeps center >= 16 clear!)
	for side: int in [-1, 1]:
		for y in range(2, clear_h + 2):
			# Drape curves gracefully inward near top valence, tied back tightly at waist (y = 14)
			var reach := 3 if y < 28 else (4 + (y - 28) / 2)
			var max_reach := mini(reach, half_w - 8)
			for step in range(0, max_reach + 1):
				var lx := side * (half_w - 2 - step)
				var fold := posmod(lx + y / 4, 2) == 0
				c.put_g(lx, y, 1, veil_a if fold else veil_b, 0)
				c.put_g(lx, y, 0, veil_b if fold else veil_a, 0)
		# Golden tie-back cord at waist height
		c.box_g(Vector3i(side * (half_w - 4), 14, -1), Vector3i(side * (half_w - 2), 15, 2), gold_g, 1)

	# Projecting +Z iron lantern bracket & eerie glowing cold-lantern above architrave (asymmetry + lit route!)
	c.box_g(Vector3i(0, clear_h + 5, 2), Vector3i(0, clear_h + 6, 6), iron_g, 0)
	c.box_g(Vector3i(-1, clear_h + 1, 5), Vector3i(1, clear_h + 5, 7), iron_g, 0)
	c.put_g(0, clear_h + 2, 6, cold_g, 0)
	c.put_g(0, clear_h + 3, 6, cold_g, 0)

	c.anchors[&"light"] = {pos = c.lp(0, clear_h + 2, 7), kind = &"COLD"}
	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"mystery_veil_curtain")


# ===================================================================== 12. twin_sanctuary_pillar

## Dualist paired-aspect monument: stepped dais bearing twin conjoined Solar (whitewash & gold) and
## Lunar (slate & pale silver) fluted columns bridged by an arched yoke and opposing +Z medallions!
static func twin_sanctuary_pillar(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var sun_st := c.grp(&"whitewash", [&"whitewash", &"ashlar", &"stone"])
	var moon_st := c.grp(&"slate", [&"slate", &"cstone", &"dstone"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var sil_g := c.grp(&"chalk", [&"chalk", &"linen", &"whitewash"])
	var lamp_g := c.grp(&"lamp", [&"lamp"])
	var cold_g := c.grp(&"coldlamp", [&"coldlamp", &"lamp"])
	var col_h: int = clampi(_safe_int(opts.get("height", 36), 36), 24, 46)

	# Stepped dual-tone stone dais + projecting +Z kneeling step (lx = -14..14, lz = -5..8)
	for lx in range(-14, 15):
		var g := sun_st if lx < 0 else moon_st
		c.box_stone(Vector3i(lx, -1, -5), Vector3i(lx, 3, 5), g)
		if absi(lx) <= 10:
			c.box_g(Vector3i(lx, -1, 6), Vector3i(lx, 1, 8), g, 0)

	# West (-X) Solar Pillar & East (+X) Lunar Pillar (lx = -7 & +7, y = 4..col_h)
	for side: int in [-1, 1]:
		var cx := side * 7
		var sg := sun_st if side < 0 else moon_st
		var tg := gold_g if side < 0 else sil_g
		c.box_g(Vector3i(cx - 3, 4, -3), Vector3i(cx + 3, 6, 3), sg, 0)
		for y in range(7, col_h - 3):
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					if absi(dx) == 2 and absi(dz) == 2:
						continue
					c.put_g(cx + dx, y, dz, sg, posmod(dx + dz, 2))
		c.box_g(Vector3i(cx - 3, col_h - 3, -3), Vector3i(cx + 3, col_h - 2, 3), tg, 0)
		c.box_g(Vector3i(cx - 3, col_h - 1, -3), Vector3i(cx + 3, col_h, 3), sg, 0)

	# Conjoined Arched Stone Yoke spanning both pillars (y = col_h + 1 .. col_h + 6)
	for lx in range(-10, 11):
		var g := sun_st if lx < 0 else moon_st
		c.box_g(Vector3i(lx, col_h + 1, -2), Vector3i(lx, col_h + 5, 2), g, 0)
	c.box_g(Vector3i(-1, col_h + 1, -2), Vector3i(1, col_h + 6, 2), gold_g, 1)

	# Crowning Solar Disc (West) & Lunar Crescent (East) medallions proud on +Z face (unmistakable asymmetry!)
	# Solar radiant disc at lx = -7, y = col_h + 6 .. col_h + 13
	for dy in range(0, 8):
		var r := 3 if (dy >= 2 and dy <= 5) else 2
		c.box_g(Vector3i(-7 - r, col_h + 6 + dy, -1), Vector3i(-7 + r, col_h + 6 + dy, 2), gold_g, 1)
	c.put_g(-7, col_h + 9, 2, lamp_g, 0)
	# Lunar crescent at lx = +7, y = col_h + 6 .. col_h + 13
	for dy in range(0, 8):
		var r := 3 if (dy >= 2 and dy <= 5) else 2
		for dx in range(-r, r + 1):
			if dx >= 0 and dy >= 2 and dy <= 5:
				continue  # hollow crescent bite on east side!
			c.box_g(Vector3i(7 + dx, col_h + 6 + dy, -1), Vector3i(7 + dx, col_h + 6 + dy, 2), sil_g, 0)
	c.put_g(6, col_h + 9, 2, cold_g, 0)

	c.anchors[&"light"] = {pos = c.lp(-7, col_h + 9, 4), kind = &"LAMP"}
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"twin_sanctuary_pillar")


# ===================================================================== 13. holy_well_canopy

## Sacred healing spring pavilion: octagonal stone spring basin filled with crystal dwater, 4 arched corner
## stone piers supporting a pitched copper/tile canopy roof with golden finial, and +Z kneeling spout trough!
static func holy_well_canopy(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"cstone"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var roof_g := c.grp(&"copper", [&"copper", &"tile", &"slate"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass"])
	var moss_g := c.grp(&"moss", [&"moss", &"dmoss"])
	var rad: int = clampi(_safe_int(opts.get("radius", 12), 12), 9, 16)

	# Grounded octagonal spring basin curb (y = -2..8) filled with shimmering healing dwater (y = 1..5)
	for y in range(-2, 9):
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				var oct := maxi(absi(lx), absi(lz)) <= rad and absi(lx) + absi(lz) <= rad + rad / 2
				if not oct:
					continue
				var rim := maxi(absi(lx), absi(lz)) >= rad - 2 or absi(lx) + absi(lz) >= rad + rad / 2 - 2
				if y <= 0:
					c.put_stone(lx, y, lz, st_g)
				elif rim:
					if y == 8:
						c.put_g(lx, y, lz, st_g, 3)
					elif y <= 2 and VoxelVolume.hash3(lx, y, lz + c.seed_val) > 0.72:
						c.put_g(lx, y, lz, moss_g, -1)
					else:
						c.put_stone(lx, y, lz, st_g)
				elif y <= 5:
					c.put_g(lx, y, lz, wat_g, 1 if y == 5 else 0)

	# 4 Corner Arched Stone Canopy Piers rising to y = 32
	var po := rad - 3
	for sx: int in [-po, po]:
		for sz: int in [-po, po]:
			c.box_stone(Vector3i(sx - 2, 0, sz - 2), Vector3i(sx + 2, 32, sz + 2), st_g)
			c.box_g(Vector3i(sx - 2, 31, sz - 2), Vector3i(sx + 2, 32, sz + 2), st_g, 3)
	# Arched stone entablature linking all 4 piers (y = 28..35)
	c.box_stone(Vector3i(-po - 2, 31, -po - 2), Vector3i(po + 2, 35, -po + 1), st_g)
	c.box_stone(Vector3i(-po - 2, 31, po - 1), Vector3i(po + 2, 35, po + 2), st_g)
	c.box_stone(Vector3i(-po - 2, 31, -po - 2), Vector3i(-po + 1, 35, po + 2), st_g)
	c.box_stone(Vector3i(po - 1, 31, -po - 2), Vector3i(po + 2, 35, po + 2), st_g)
	# Corner arch spandrel knees
	for sx: int in [-po + 3, po - 3]:
		c.box_stone(Vector3i(sx - 1, 27, po - 1), Vector3i(sx + 1, 30, po + 1), st_g)
		c.box_stone(Vector3i(sx - 1, 27, -po - 1), Vector3i(sx + 1, 30, -po + 1), st_g)

	# Stepped Pyramidal Verdigris-Copper Canopy Roof & Golden Sacred Finial (y = 36..52)
	for step in range(0, po + 4):
		var rr := po + 3 - step
		if rr < 0:
			break
		c.box_g(Vector3i(-rr, 36 + step, -rr), Vector3i(rr, 36 + step, rr), roof_g, 1 if step % 2 == 0 else 0)
	var top_y := 36 + po + 3
	c.box_g(Vector3i(-1, top_y, -1), Vector3i(1, top_y + 2, 1), gold_g, 1)
	c.box_g(Vector3i(0, top_y + 3, 0), Vector3i(0, top_y + 7, 0), gold_g, 1)

	# Projecting +Z Kneeling Step, Bronze Lion Spout & Overflow Drinking Trough (lz = rad+1..rad+7 -> clear asymmetry!)
	c.box_stone(Vector3i(-5, -1, rad + 1), Vector3i(5, 3, rad + 6), st_g)
	c.box_g(Vector3i(-3, 2, rad + 2), Vector3i(3, 3, rad + 5), wat_g, 1)
	c.box_g(Vector3i(-1, 5, rad), Vector3i(1, 6, rad + 2), gold_g, 1)
	c.box_g(Vector3i(0, 3, rad + 2), Vector3i(0, 5, rad + 2), wat_g, 1)

	c.anchors[&"spring_water"] = c.lp(0, 5, 0)
	c.use_points.append(c.lp(0, 0, rad + 10))
	return c.result(&"holy_well_canopy")


# ===================================================================== 14. sky_burial_dakhma_ring

## Stark circular Tower of Silence (Dakhma) exposure terrace: thick battered stone perimeter drum,
## concentric radial causeway ring draining to a grated central bone-well, and +Z ceremonial entrance stairs!
static func sky_burial_dakhma_ring(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"dstone", &"ashlar"])
	var fl_g := c.grp(&"cobble", [&"dflag", &"cobble", &"ashlar"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var bone_g := c.grp(&"bone", [&"bone", &"chalk", &"linen"])
	var outer_r: int = clampi(_safe_int(opts.get("radius", 22), 22), 15, 28)
	var wall_h: int = clampi(_safe_int(opts.get("height", 20), 20), 12, 32)
	var deck_y: int = clampi(_safe_int(opts.get("deck_y", 8), 8), 4, wall_h - 6)
	var inner_r := outer_r - 5

	# Battered Cylindrical Ashlar Drum Wall + Elevated Concentric Exposure Platform Deck!
	for y in range(-2, wall_h + 1):
		var br := outer_r + (2 if y < 6 else (1 if y < 12 else 0))
		for lz in range(-br, br + 1):
			for lx in range(-br, br + 1):
				var d := sqrt(float(lx * lx + lz * lz))
				if d > float(br) + 0.35:
					continue
				var in_portal := lz > 0 and absi(lx) <= 5 and y >= deck_y and y < wall_h - 2
				if y < deck_y:
					# Solid grounded circular core beneath terrace (central bone well recessed at y = deck_y-2..deck_y-1)
					if d <= 5.2 and y >= deck_y - 2:
						continue
					c.put_stone(lx, y, lz, st_g)
				elif d >= float(inner_r) - 0.35:
					if in_portal:
						continue
					if y == wall_h:
						c.put_g(lx, y, lz, st_g, 2)
					else:
						c.put_stone(lx, y, lz, st_g)
				elif y == deck_y:
					# Concentric exposure terrace ring with radial drainage grooves
					if d > 5.2:
						var radial := absi(lx) <= 1 or absi(lz) <= 1
						c.put_g(lx, y - 1, lz, st_g if radial else fl_g, 0 if radial else -1)

	# Central Grated Bone-Well Iron Lattice (flush at y = deck_y - 1 -> 6-connected to rim!)
	for lx in range(-6, 7):
		for lz in range(-6, 7):
			if lx * lx + lz * lz <= 36:
				if posmod(lx, 2) == 0 or posmod(lz, 2) == 0:
					c.put_g(lx, deck_y - 1, lz, iron_g, 0)

	# Stepped Ceremonial Stone Entrance Portal & +Z Exterior Steps climbing to deck_y (clear asymmetry!)
	c.box_stone(Vector3i(-7, -2, outer_r - 2), Vector3i(-5, wall_h + 3, outer_r + 3), st_g)
	c.box_stone(Vector3i(5, -2, outer_r - 2), Vector3i(7, wall_h + 3, outer_r + 3), st_g)
	c.box_stone(Vector3i(-7, wall_h - 2, outer_r - 2), Vector3i(7, wall_h + 3, outer_r + 3), st_g)
	var steps := ceili(float(deck_y) / 4.0)
	for s in range(0, steps):
		var sy := maxi(1, deck_y - (s + 1) * 4)
		c.box_stone(Vector3i(-6, -1, outer_r + 3 + s * 4), Vector3i(6, sy - 1, outer_r + 6 + s * 4), st_g)
	# Weathered bone-fence ritual marker posts flanking entrance steps
	for sx: int in [-9, 9]:
		c.box_g(Vector3i(sx, -1, outer_r + 6), Vector3i(sx, 11, outer_r + 6), bone_g, 0)
		c.box_g(Vector3i(sx - 1, 9, outer_r + 6), Vector3i(sx + 1, 9, outer_r + 6), bone_g, 1)

	c.anchors[&"bone_well"] = c.lp(0, deck_y, 0)
	c.anchors[&"terrace_y"] = c.lp(0, deck_y, 0)
	c.use_points.append(c.lp(0, 0, outer_r + 12))
	return c.result(&"sky_burial_dakhma_ring")


# ===================================================================== 15. columbarium_urn_wall

## Classical urban funerary columbarium wall: dressed ashlar facade with pilasters, moulded cornice,
## 2 tiers of 5 recessed arched loculi niches holding clay & bronze ash urns, and +Z offering shelf!
static func columbarium_urn_wall(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"granite"])
	var clay_g := c.grp(&"clay", [&"clay", &"brick", &"pot"])
	var brass_g := c.grp(&"brass", [&"brass", &"copper", &"gold"])
	var lamp_g := c.grp(&"lamp", [&"lamp"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 22), 22), 14, 34)
	var wall_h: int = clampi(_safe_int(opts.get("height", 38), 38), 28, 46)

	# Grounded thick ashlar niche wall (lz = -5..2) + proud +Z stone offering ledge (lz = 3..6, y = -1..6)
	c.box_stone(Vector3i(-half_w, -1, -5), Vector3i(half_w, wall_h, 2), st_g)
	c.box_stone(Vector3i(-half_w + 2, -1, 3), Vector3i(half_w - 2, 5, 6), st_g)
	c.box_g(Vector3i(-half_w + 1, 6, 3), Vector3i(half_w - 1, 6, 7), st_g, 3)

	# Moulded top entablature frieze & projecting classical cornice on +Z face (y = wall_h + 1 .. wall_h + 5)
	c.box_g(Vector3i(-half_w - 1, wall_h + 1, -5), Vector3i(half_w + 1, wall_h + 3, 3), st_g, 3)
	c.box_g(Vector3i(-half_w - 2, wall_h + 4, -5), Vector3i(half_w + 2, wall_h + 5, 4), st_g, 3)

	# Flanking fluted pilasters along +Z face
	for px: int in [-half_w + 1, half_w - 1]:
		c.box_g(Vector3i(px - 1, 0, 3), Vector3i(px + 1, wall_h, 3), st_g, 3)

	# Two Tiers of Recessed Arched Funerary Loculi Niches holding grounded Ash Urns (carved at lz = 0..2)!
	var tier_ys := [11, 24]
	var spacing := 8
	for ti in tier_ys.size():
		var ny0: int = tier_ys[ti]
		if ny0 + 9 > wall_h:
			break
		var nx := -half_w + 6
		var ni := 0
		while nx <= half_w - 6:
			# Carve arched recess (5 wide x 8 tall, depth 3 vox at lz = 0..2, solid stone back at lz = -5..-1!)
			for dy in range(0, 8):
				for dx in range(-2, 3):
					if dy == 7 and absi(dx) == 2:
						continue
					c.clear(nx + dx, ny0 + dy, 2)
					c.clear(nx + dx, ny0 + dy, 1)
					c.clear(nx + dx, ny0 + dy, 0)
			# Grounded sculpted funerary ash urn resting cleanly on niche sill (y = ny0 .. ny0 + 4, lz = 0..1)
			var ug: StringName = brass_g if posmod(ni + ti + c.seed_val, 3) == 0 else clay_g
			c.box_g(Vector3i(nx - 1, ny0, 0), Vector3i(nx + 1, ny0, 1), ug, 0)
			c.box_g(Vector3i(nx - 1, ny0 + 1, 0), Vector3i(nx + 1, ny0 + 3, 1), ug, 1)
			c.put_g(nx, ny0 + 4, 1, ug, 0)
			nx += spacing
			ni += 1

	# Warm Memorial Votive Lamps resting on +Z stone offering ledge
	for lx: int in [-half_w / 2, 0, half_w / 2]:
		c.box_g(Vector3i(lx, 7, 5), Vector3i(lx, 8, 5), brass_g, 0)
		c.put_g(lx, 9, 5, lamp_g, 0)

	c.anchors[&"lamp"] = c.lp(0, 9, 5)
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"columbarium_urn_wall")


# ===================================================================== 16. leper_quarantine_bell

## Quarantine lazar-house roadside warning bell-cote & alms-passing hatch: stone plinth with +Z alms shelf,
## chalk quarantine warning mark, timber belfry frame, hung bronze bell + iron pull-chain, and gable hood!
static func leper_quarantine_bell(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"cobble", &"ashlar"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var roof_g := c.grp(&"roof", [&"shingle", &"slate", &"tile"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var chalk_g := c.grp(&"chalk", [&"chalk", &"whitewash", &"linen"])
	var cold_g := c.grp(&"coldlamp", [&"coldlamp", &"lamp"])

	# Grounded stone quarantine gate-post base (lx = -7..7, lz = -5..4, y = -1..12)
	c.box_stone(Vector3i(-7, -1, -5), Vector3i(7, 12, 4), st_g)
	# Projecting +Z Alms-Passing Shelf & Recessed Charity Bowl + Chalk Warning Cross (+Z asymmetry!)
	c.box_stone(Vector3i(-5, 6, 5), Vector3i(5, 8, 9), st_g)
	c.box_g(Vector3i(-2, 9, 6), Vector3i(2, 10, 8), brass_g, 0)  # alms dish
	# Chalk quarantine warning cross painted on +Z front face of stone base
	c.box_g(Vector3i(0, 1, 4), Vector3i(0, 5, 4), chalk_g, 0)
	c.box_g(Vector3i(-2, 3, 4), Vector3i(2, 3, 4), chalk_g, 0)

	# 4 Stout Timber Belfry Posts & Cross-Braced Head Beam (y = 13..34)
	for sx: int in [-6, 5]:
		for sz: int in [-4, 2]:
			c.box_t(Vector3i(sx, 13, sz), Vector3i(sx + 1, 34, sz + 1), true, tim_g)
	c.box_t(Vector3i(-6, 33, -4), Vector3i(6, 35, 3), false, tim_g)

	# Suspended Bronze Quarantine Bell + 6-Connected Iron Pull-Chain running down east post!
	c.box_g(Vector3i(-1, 30, -1), Vector3i(1, 33, 0), iron_g, 0)
	c.box_g(Vector3i(-2, 26, -2), Vector3i(2, 29, 1), brass_g, 0)
	c.box_g(Vector3i(-3, 23, -3), Vector3i(3, 25, 2), brass_g, 1)
	c.put_g(0, 22, 0, iron_g, 1)  # bell clapper
	# Pull-chain lever arm from bell yoke to east post and straight down to hand height (y = 11)
	c.box_g(Vector3i(1, 31, 0), Vector3i(5, 31, 0), iron_g, 0)
	c.box_g(Vector3i(4, 11, 0), Vector3i(4, 31, 0), iron_g, 0)
	c.box_g(Vector3i(3, 10, 0), Vector3i(5, 11, 0), iron_g, 1)

	# Steep Pitched Belfry Shingle Hood Roof (y = 36..44) + +Z Warding Cold-Lantern Bracket
	for step in 8:
		var hw := 8 - step
		c.box_g(Vector3i(-hw, 36 + step, -6), Vector3i(hw, 36 + step, 5), roof_g, step % 2)
	c.box_g(Vector3i(-5, 24, 3), Vector3i(-5, 25, 7), iron_g, 0)
	c.box_g(Vector3i(-6, 20, 6), Vector3i(-4, 24, 8), iron_g, 0)
	c.put_g(-5, 21, 7, cold_g, 0)
	c.put_g(-5, 22, 7, cold_g, 0)

	c.anchors[&"light"] = {pos = c.lp(-5, 22, 8), kind = &"COLD"}
	c.anchors[&"bell"] = c.lp(0, 26, 0)
	c.use_points.append(c.lp(0, 0, 13))
	return c.result(&"leper_quarantine_bell")


# ===================================================================== 17. necropolis_crypt_portal

## Monumental dark-stone classical tomb entrance facade: fluted pilasters, carved pediment with
## bone/chalk keystone, wide clear walkable iron-gated opening (17x35), and flanking +Z cold-lantern bollards!
static func necropolis_crypt_portal(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"dstone", &"ashlar"])
	var trim_g := c.grp(&"stone", [&"ashlar", &"granite", &"cstone"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var bone_g := c.grp(&"bone", [&"bone", &"chalk", &"linen"])
	var cold_g := c.grp(&"coldlamp", [&"coldlamp", &"lamp"])
	var half_open: int = clampi(_safe_int(opts.get("half_open", 8), 8), 7, 11)
	var clear_h: int = clampi(_safe_int(opts.get("clear_h", 35), 35), 34, 42)
	var outer_w := half_open + 9

	# Heavy Grounded Flanking Tomb Piers & Overhead Entablature (lz = -3..3)
	c.box_stone(Vector3i(-outer_w, -2, -3), Vector3i(-half_open - 1, clear_h + 6, 3), st_g)
	c.box_stone(Vector3i(half_open + 1, -2, -3), Vector3i(outer_w, clear_h + 6, 3), st_g)
	c.box_stone(Vector3i(-outer_w - 1, clear_h, -3), Vector3i(outer_w + 1, clear_h + 6, 4), st_g)

	# Clear full walkable central tomb portal opening (lx = -half_open..half_open, y = 0..clear_h-1)
	for y in range(0, clear_h):
		for lz in range(-4, 5):
			for lx in range(-half_open, half_open + 1):
				c.clear(lx, y, lz)

	# Paired Fluted Classical Pilasters proud on +Z facade + Open Forged-Iron Crypt Gates folded inward
	for sx: int in [-half_open - 4, half_open + 4]:
		c.box_g(Vector3i(sx - 2, -1, 4), Vector3i(sx + 2, 2, 5), trim_g, 3)
		c.box_stone(Vector3i(sx - 1, 3, 4), Vector3i(sx + 1, clear_h - 1, 5), trim_g)
		c.box_g(Vector3i(sx - 2, clear_h - 1, 4), Vector3i(sx + 2, clear_h + 1, 5), trim_g, 3)
	# Open wrought-iron crypt gates swung back along -Z cheeks so walkthrough stays 100% clear!
	for side: int in [-1, 1]:
		var gx := side * half_open
		for y in range(0, clear_h - 3):
			for dz in range(-6, 0):
				if y == 2 or y == clear_h / 2 or y == clear_h - 4 or dz == -6 or dz == -1 or posmod(dz, 2) == 0:
					c.put_g(gx, y, dz, iron_g, 0)

	# Triangular Classical Tomb Pediment + Carved Skull/Chalk Crest Medallion (y = clear_h+7 .. clear_h+16)
	for step in 10:
		var hw := outer_w + 1 - step * 2
		if hw < 1:
			break
		c.box_stone(Vector3i(-hw, clear_h + 7 + step, -2), Vector3i(hw, clear_h + 7 + step, 4), trim_g)
		if step >= 2 and step <= 6:
			var rw := mini(3, 3 - absi(step - 4))
			c.box_g(Vector3i(-rw, clear_h + 7 + step, 5), Vector3i(rw, clear_h + 7 + step, 5), bone_g, 0)

	# Twin Flanking +Z Warding Cold-Lantern Obelisk Bollards (lz = 7..11 -> strong +Z asymmetry + lit route!)
	for sx: int in [-half_open - 4, half_open + 4]:
		c.box_stone(Vector3i(sx - 2, -2, 7), Vector3i(sx + 2, 16, 11), st_g)
		c.box_g(Vector3i(sx - 1, 17, 8), Vector3i(sx + 1, 21, 10), iron_g, 0)
		c.put_g(sx, 18, 9, cold_g, 0)
		c.put_g(sx, 19, 9, cold_g, 0)

	c.anchors[&"passage"] = c.lp(0, 0, 0)
	c.anchors[&"light"] = {pos = c.lp(-half_open - 4, 19, 10), kind = &"COLD"}
	c.use_points.append(c.lp(0, 0, 14))
	return c.result(&"necropolis_crypt_portal")


# ===================================================================== 18. anatomy_operating_ring

## Octagonal Renaissance medical anatomy theatre pit: surrounding timber balustrade ring (open +Z entry),
## fluted stone dissecting pedestal & tilted slab operating table, brass surgical tray, and +Z lecturer's podium!
static func anatomy_operating_ring(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"cstone"])
	var fl_g := c.grp(&"cobble", [&"dflag", &"cobble", &"ashlar"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var lin_g := c.grp(&"linen", [&"linen", &"chalk", &"canvas"])
	var rad: int = clampi(_safe_int(opts.get("radius", 16), 16), 13, 20)

	# Grounded Octagonal Stone Operating Pit Floor (y = -1) with Recessed Drainage Ring Groove
	for lz in range(-rad, rad + 1):
		for lx in range(-rad, rad + 1):
			var oct := maxi(absi(lx), absi(lz)) <= rad and absi(lx) + absi(lz) <= rad + rad / 2
			if not oct:
				continue
			var rim := maxi(absi(lx), absi(lz)) >= rad - 1 or absi(lx) + absi(lz) >= rad + rad / 2 - 1
			var open_entry := lz > 0 and absi(lx) <= 5
			c.put_g(lx, -1, lz, st_g if rim else fl_g, 0 if rim else -1)
			if rim and not open_entry:
				# Timber balustrade rail enclosing the pit (y = 0..12, solid knee wall + posts + top handrail!)
				var is_post := absi(lx) <= 1 or absi(lz) <= 1 or absi(absi(lx) - absi(lz)) <= 1 or (lz > 0 and absi(lx) == 6)
				c.box_t(Vector3i(lx, 0, lz), Vector3i(lx, 5, lz), false, tim_g)
				if is_post:
					c.box_t(Vector3i(lx, 6, lz), Vector3i(lx, 12, lz), true, tim_g)
				else:
					c.put_g(lx, 12, lz, plk_g, 0)
					c.put_g(lx, 9, lz, tim_g, 1)

	# Central Fluted Stone Pedestal & Tilted Slab Dissecting Table (lx = -7..7, lz = -3..3, y = 0..11)
	c.box_stone(Vector3i(-4, 0, -2), Vector3i(4, 2, 2), st_g)
	c.box_stone(Vector3i(-3, 3, -1), Vector3i(3, 8, 1), st_g)
	c.box_stone(Vector3i(-7, 9, -3), Vector3i(7, 10, 3), st_g)
	c.box_g(Vector3i(-6, 11, -3), Vector3i(6, 11, 0), st_g, 3)  # gently angled head tilt toward -Z!
	# Iron restraint cleats along table rim
	for rx: int in [-6, 6]:
		c.put_g(rx, 11, 3, iron_g, 0)
		c.put_g(rx, 11, -3, iron_g, 0)

	# East Brass Surgical Instrument Tray Stand (lx = 9..13, lz = -3..2, y = 0..11) -> +X asymmetry!
	c.box_t(Vector3i(11, 0, -1), Vector3i(11, 9, 0), true, tim_g)
	c.box_t(Vector3i(9, 0, -2), Vector3i(13, 1, 1), false, tim_g)
	c.box_g(Vector3i(9, 10, -2), Vector3i(13, 10, 1), brass_g, 1)
	c.box_g(Vector3i(10, 11, -1), Vector3i(12, 11, 0), iron_g, 1)

	# Projecting +Z Senior Physician's Lecture Podium flanking entrance (lx = 8..13, lz = rad..rad+4 -> +Z asymmetry!)
	c.box_t(Vector3i(8, -1, rad), Vector3i(13, 14, rad + 3), true, tim_g)
	c.box_t(Vector3i(7, 15, rad - 1), Vector3i(14, 15, rad + 4), false, plk_g)
	c.box_g(Vector3i(9, 16, rad), Vector3i(12, 16, rad + 2), lin_g, 0)  # anatomical folio

	c.anchors[&"table_top"] = c.lp(0, 12, 0)
	c.anchors[&"pit_center"] = c.lp(0, 0, 0)
	c.use_points.append(c.lp(0, 0, rad + 6))
	return c.result(&"anatomy_operating_ring")
