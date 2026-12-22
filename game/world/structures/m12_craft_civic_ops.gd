class_name M12CraftCivicOps
extends RefCounted
## The 18 reusable M12 Pack A (Craft, Commerce, Rural & Urban Civic) voxel builder operations
## (docs/STRUCTURES.md §11, docs/STYLE_RULES.md, docs/SCALE.md).
##
## Ops:
##   bazaar_vault_arcade, printing_press, shipyard_slipway, butcher_gantry, tanning_vat_row,
##   dye_drying_frame, jacquard_loom, potter_wheel_kiln, glass_glory_hole, cooper_cask_rack,
##   goldsmith_vault, bowyer_tiller_bench, quarry_derrick_step, dovecote_pigeonhole_drum,
##   salt_evaporation_pan, shanty_patch_lean_to, theatre_proscenium_stage, gaming_dice_table
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above ground/floor.
##   - Every op accepts opts: {facing: Vector3i, materials: Dictionary, seed: int, ...}.
##   - Every op returns {op, origin, facing, bounds: AABB, min_p, max_p, use_points: Array, anchors: Dictionary, voxels: int}.
##   - Every solid voxel placed by every op is 6-connected to its grounded base (zero floating voxels).
##   - Cloth/banners/awnings/curtains strictly use matte non-swaying, non-glowing groups (STYLE_RULES §3.4).
##   - Deterministic only: zero bare global RNG calls.

const OP_NAMES: Array[StringName] = [
	&"bazaar_vault_arcade",
	&"printing_press",
	&"shipyard_slipway",
	&"butcher_gantry",
	&"tanning_vat_row",
	&"dye_drying_frame",
	&"jacquard_loom",
	&"potter_wheel_kiln",
	&"glass_glory_hole",
	&"cooper_cask_rack",
	&"goldsmith_vault",
	&"bowyer_tiller_bench",
	&"quarry_derrick_step",
	&"dovecote_pigeonhole_drum",
	&"salt_evaporation_pan",
	&"shanty_patch_lean_to",
	&"theatre_proscenium_stage",
	&"gaming_dice_table",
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
		&"bazaar_vault_arcade":      return bazaar_vault_arcade(vol, pal, origin, opts)
		&"printing_press":           return printing_press(vol, pal, origin, opts)
		&"shipyard_slipway":         return shipyard_slipway(vol, pal, origin, opts)
		&"butcher_gantry":           return butcher_gantry(vol, pal, origin, opts)
		&"tanning_vat_row":          return tanning_vat_row(vol, pal, origin, opts)
		&"dye_drying_frame":         return dye_drying_frame(vol, pal, origin, opts)
		&"jacquard_loom":            return jacquard_loom(vol, pal, origin, opts)
		&"potter_wheel_kiln":        return potter_wheel_kiln(vol, pal, origin, opts)
		&"glass_glory_hole":         return glass_glory_hole(vol, pal, origin, opts)
		&"cooper_cask_rack":         return cooper_cask_rack(vol, pal, origin, opts)
		&"goldsmith_vault":          return goldsmith_vault(vol, pal, origin, opts)
		&"bowyer_tiller_bench":      return bowyer_tiller_bench(vol, pal, origin, opts)
		&"quarry_derrick_step":      return quarry_derrick_step(vol, pal, origin, opts)
		&"dovecote_pigeonhole_drum": return dovecote_pigeonhole_drum(vol, pal, origin, opts)
		&"salt_evaporation_pan":     return salt_evaporation_pan(vol, pal, origin, opts)
		&"shanty_patch_lean_to":     return shanty_patch_lean_to(vol, pal, origin, opts)
		&"theatre_proscenium_stage": return theatre_proscenium_stage(vol, pal, origin, opts)
		&"gaming_dice_table":        return gaming_dice_table(vol, pal, origin, opts)
		_:
			push_error("M12CraftCivicOps: unknown op %s" % op_name)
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
		seed_val = M12CraftCivicOps._safe_int(opts.get("seed", 1), 1)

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

	func box_brick(a: Vector3i, b: Vector3i, group := &"brick") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_brick(x, y, z, group)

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


# ===================================================================== 1. bazaar_vault_arcade

## Vaulted bazaar arcade entrance arch with voussoir stone ring, miniature dome lantern,
## and front (+Z) striped matte cloth awning canopy (clear opening >= 18x34 for H1/H4!).
static func bazaar_vault_arcade(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"ochre", &"stone"])
	var dome_g := c.grp(&"tile", [&"tile", &"brick", &"ochre"])
	var aw_a := c.grp(&"ribbon", [&"rug", &"rpaint", &"dpaint"])
	var aw_b := c.grp(&"canvas", [&"canvas", &"linen"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"ochre"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp"])
	var open_hw: int = clampi(_safe_int(opts.get("open_hw", 9), 9), 7, 13)
	var pier_w: int = clampi(_safe_int(opts.get("pier_w", 5), 5), 4, 8)
	var spring_y: int = clampi(_safe_int(opts.get("spring_y", 34), 34), 32, 38)
	var arch_rise: int = clampi(_safe_int(opts.get("arch_rise", 8), 8), 5, 11)
	var depth_h: int = clampi(_safe_int(opts.get("depth_half", 4), 4), 3, 6)
	var total_hw := open_hw + pier_w
	var top_y := spring_y + arch_rise + 4

	# Grounded piers & plinths (never intruding inside [-open_hw .. +open_hw]!)
	for side: int in [-1, 1]:
		var x_a := side * (open_hw + 1)
		var x_b := side * total_hw
		var lo_x := mini(x_a, x_b)
		var hi_x := maxi(x_a, x_b)
		c.box_stone(Vector3i(lo_x, -2, -depth_h), Vector3i(hi_x, top_y, depth_h), st_g)
		c.box_stone(Vector3i(lo_x - (1 if side < 0 else 0), -2, -depth_h - 1), Vector3i(hi_x + (1 if side > 0 else 0), 4, depth_h + 1), st_g)
		# Decorative alternating warm ochre band courses on front face
		for by: int in [10, 18, 26]:
			c.box_g(Vector3i(lo_x, by, depth_h), Vector3i(hi_x, by + 1, depth_h), dome_g, 0)

	# Voussoir arch ring & spandrel parapet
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

	# Molded cornice cap + crowning ribbed bazaar mini-dome & brass crescent finial!
	c.box_g(Vector3i(-total_hw - 1, top_y + 1, -depth_h - 1), Vector3i(total_hw + 1, top_y + 2, depth_h + 1), st_g, 0)
	var d_base := top_y + 3
	var d_h := 11
	for dy in range(0, d_h + 1):
		var t := float(dy) / float(d_h)
		var rad := maxf(2.0, 9.0 * sqrt(maxf(0.05, 1.0 - t * t * 0.94)))
		var ri := ceili(rad)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= rad and (dy == 0 or d >= rad - 2.4):
					var stripe := posmod(roundi(atan2(float(dz), float(dx)) * 6.0 / PI), 2) == 0
					c.put_g(dx, d_base + dy, dz, dome_g if stripe else st_g, dy % 2)
	c.box_g(Vector3i(-1, d_base + d_h + 1, -1), Vector3i(1, d_base + d_h + 2, 1), gold_g, 1)
	c.box_g(Vector3i(0, d_base + d_h + 3, 0), Vector3i(0, d_base + d_h + 5, 0), gold_g, 1)

	# Projecting +Z striped matte cloth bazaar canopy valance (strictly >= 35 vox clear!)
	for lz in range(depth_h + 1, depth_h + 8):
		var ay := top_y - 3 - (lz - depth_h) / 2
		for lx in range(-total_hw, total_hw + 1):
			var stp := posmod(lx + total_hw, 6) < 3
			var ag: StringName = aw_a if stp else aw_b
			c.put_g(lx, ay, lz, ag, 0)
			c.put_g(lx, ay - 1, lz, ag, 1)
			if lz == depth_h + 7 and posmod(lx + total_hw, 3) != 0:
				c.put_g(lx, ay - 2, lz, ag, 0)

	# Hanging brass lanterns flanking piers on +Z face (high, outside walkway!)
	for sx: int in [-open_hw - 3, open_hw + 3]:
		c.box_g(Vector3i(sx, 27, depth_h + 1), Vector3i(sx, 28, depth_h + 3), iron_g, 0)
		c.box_g(Vector3i(sx - 1, 24, depth_h + 2), Vector3i(sx + 1, 26, depth_h + 4), iron_g, 0)
		c.put_g(sx, 25, depth_h + 3, lamp_g, 0)

	c.anchors[&"gate"] = c.lp(0, 0, 0)
	c.anchors[&"light"] = {pos = c.lp(0, 26, depth_h + 4), kind = &"LAMP"}
	c.use_points.append(c.lp(0, 0, depth_h + 10))
	return c.result(&"bazaar_vault_arcade")


# ===================================================================== 2. printing_press

## Heavy medieval oak screw printing press with sliding coffin carriage, inked platen,
## pull-bar lever, and adjacent grounded type-case lectern & paper stacks.
static func printing_press(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var paper_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var ink_g := c.grp(&"dark", [&"dark", &"char", &"dstone"])
	var book_g := c.grp(&"book", [&"book", &"rpaint", &"rug"])

	# Grounded heavy oak press frame base feet & twin cheeks (lx = -7..1, lz = -5..3)
	c.box_t(Vector3i(-8, -1, -6), Vector3i(2, 1, 6), false, tim_g)
	c.box_t(Vector3i(-7, 1, -4), Vector3i(-5, 24, -2), true, tim_g)
	c.box_t(Vector3i(-1, 1, -4), Vector3i(1, 24, -2), true, tim_g)
	# Heavy head beam, winter beam & cap cornice
	c.box_t(Vector3i(-8, 22, -5), Vector3i(2, 25, -1), false, tim_g)
	c.box_t(Vector3i(-7, 9, -5), Vector3i(1, 11, -1), false, tim_g)
	# Sliding wooden press bed & coffin projecting +Z (lz = -4..5, y = 10..11)
	c.box_t(Vector3i(-6, 10, -4), Vector3i(0, 11, 5), false, plk_g)
	# Front trestle leg supporting projecting sliding carriage (+Z)
	c.box_t(Vector3i(-5, 0, 4), Vector3i(-4, 9, 5), true, tim_g)
	c.box_t(Vector3i(-2, 0, 4), Vector3i(-1, 9, 5), true, tim_g)
	# Freshly printed linen broadsheet & inked lead type chase resting on carriage!
	c.box_g(Vector3i(-5, 12, -3), Vector3i(-1, 12, 4), paper_g, 0)
	c.put_g(-4, 12, -1, ink_g, 0)
	c.put_g(-2, 12, -1, ink_g, 0)
	c.put_g(-3, 12, 1, ink_g, 0)
	c.put_g(-4, 12, 2, ink_g, 0)
	# Vertical iron screw spindle & square iron platen descending from head beam to sheet!
	c.box_g(Vector3i(-3, 14, -3), Vector3i(-3, 22, -3), iron_g, 1)
	c.box_g(Vector3i(-5, 13, -4), Vector3i(-1, 14, -2), iron_g, 0)
	# Pulling rounce bar lever sticking out +X/+Z from spindle!
	c.line6(Vector3i(-3, 18, -3), Vector3i(4, 17, 2), iron_g, 0, 0)
	c.box_g(Vector3i(4, 16, 2), Vector3i(5, 17, 3), tim_g, 0)

	# Adjacent grounded compositor's type-case cabinet & bound book stacks (+X side, lx = 4..10)
	c.box_t(Vector3i(4, -1, -5), Vector3i(10, 10, 2), false, tim_g)
	c.box_g(Vector3i(5, 11, -4), Vector3i(9, 11, 1), plk_g, 1)
	# Tilted lead type-case tray + ink dabber + stacked freshly printed paper reams
	c.box_g(Vector3i(5, 12, -4), Vector3i(9, 13, -1), ink_g, 0)
	c.box_g(Vector3i(5, 12, 0), Vector3i(9, 14, 2), paper_g, 0)
	c.box_g(Vector3i(5, 12, -3), Vector3i(6, 13, -2), book_g, 0)

	c.anchors[&"press"] = c.lp(-3, 12, 2)
	c.use_points.append(c.lp(-2, 0, 9))
	return c.result(&"printing_press")


# ===================================================================== 3. shipyard_slipway

## Inclined heavy timber launching slipway ways cradling a ribbed wooden ship hull under construction
## with curved rising stempost (+Z), stern transom (-Z), keel blocks, and timber shoring props.
static func shipyard_slipway(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"goak", &"wood"])
	var dark_g := c.grp(&"doak", [&"doak", &"dtimber", &"bark", &"oak"])
	var plk_g := c.grp(&"plank", [&"plank", &"goak", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var half_len: int = clampi(_safe_int(opts.get("half_len", 20), 20), 14, 26)
	var half_beam: int = clampi(_safe_int(opts.get("half_beam", 9), 9), 7, 12)

	# Grounded transverse slipway sleepers & twin greased timber launch rails sloping slightly toward +Z!
	for lz in range(-half_len, half_len + 1):
		var t := float(lz + half_len) / float(half_len * 2)  # 0 at -Z (high stern), 1 at +Z (water bow)
		var way_y := roundi(lerpf(3.0, 0.0, t))
		if posmod(lz + half_len, 4) == 0:
			c.box_t(Vector3i(-half_beam - 2, -2, lz), Vector3i(half_beam + 2, way_y, lz + 1), false, dark_g)
		# Longitudinal heavy launch skids
		for sx: int in [-5, 5]:
			c.box_t(Vector3i(sx - 1, -1, lz), Vector3i(sx + 1, way_y + 1, lz), false, tim_g)
		# Central heavy oak keel beam resting on keel blocks (y = way_y + 2..way_y + 4)
		if lz >= -half_len + 4 and lz <= half_len - 4:
			c.box_t(Vector3i(-1, way_y + 1, lz), Vector3i(1, way_y + 4, lz), false, dark_g)

	# Curved soaring oak stempost at +Z prow (iconic ship silhouette, 6-connected via line6!)
	var bow_z := half_len - 4
	c.line6(Vector3i(0, 4, bow_z), Vector3i(0, 12, bow_z + 4), dark_g, 0, 1)
	c.line6(Vector3i(0, 12, bow_z + 4), Vector3i(0, 22, bow_z + 6), dark_g, 0, 1)
	c.line6(Vector3i(0, 22, bow_z + 6), Vector3i(0, 27, bow_z + 7), tim_g, 0, 0)
	# Sternpost & flat oak stern transom at -Z
	var stern_z := -half_len + 4
	c.box_t(Vector3i(-5, 4, stern_z - 1), Vector3i(5, 16, stern_z + 1), false, dark_g)
	c.box_t(Vector3i(-6, 15, stern_z - 1), Vector3i(6, 18, stern_z + 1), false, tim_g)

	# 7 pairs of curved 6-connected oak hull frame ribs + lower plank strakes & top gunwale sheer rail!
	var rib_zs: Array[int] = []
	for k in 7:
		var rz := roundi(lerpf(float(stern_z + 3), float(bow_z - 2), float(k) / 6.0))
		rib_zs.append(rz)
		var norm := (float(rz) / float(half_len - 3))
		var beam := maxf(3.5, float(half_beam) * sqrt(maxf(0.18, 1.0 - norm * norm * 0.72)))
		var bx := roundi(beam)
		var way_rz := roundi(lerpf(3.0, 0.0, float(rz + half_len) / float(half_len * 2)))
		var base_y := way_rz + 3
		var top_y := 18 + (2 if rz > 6 else 0)
		for side: int in [-1, 1]:
			c.line6(Vector3i(0, base_y, rz), Vector3i(side * (bx - 2), base_y + 3, rz), tim_g, 0, 0)
			c.line6(Vector3i(side * (bx - 2), base_y + 3, rz), Vector3i(side * bx, base_y + 8, rz), tim_g, 0, 0)
			c.line6(Vector3i(side * bx, base_y + 8, rz), Vector3i(side * bx, top_y, rz), tim_g, 0, 0)
			# Grounded angled timber shore prop bracing mid-hull ribs to slipway deck
			if k % 2 == 1:
				c.line6(Vector3i(side * (bx + 2), 0, rz), Vector3i(side * bx, base_y + 9, rz), dark_g, 1, 0)

	# Continuous lower hull planking strakes & upper gunwale sheer rail linking all ribs 6-connected!
	for i in range(0, rib_zs.size() - 1):
		var z_a := rib_zs[i]
		var z_b := rib_zs[i + 1]
		var na := float(z_a) / float(half_len - 3)
		var nb := float(z_b) / float(half_len - 3)
		var xa := roundi(maxf(3.5, float(half_beam) * sqrt(maxf(0.18, 1.0 - na * na * 0.72))))
		var xb := roundi(maxf(3.5, float(half_beam) * sqrt(maxf(0.18, 1.0 - nb * nb * 0.72))))
		for side: int in [-1, 1]:
			c.line6(Vector3i(side * (xa - 1), 8, z_a), Vector3i(side * (xb - 1), 8, z_b), plk_g, 0, 0)
			c.line6(Vector3i(side * xa, 10, z_a), Vector3i(side * xb, 10, z_b), plk_g, 1, 0)
			c.line6(Vector3i(side * xa, 12, z_a), Vector3i(side * xb, 12, z_b), plk_g, 0, 0)
			c.line6(Vector3i(side * xa, 18, z_a), Vector3i(side * xb, 18, z_b), dark_g, 0, 0)
	# Tie bow rib strakes cleanly into the stempost & stern ribs into transom!
	var first_z := rib_zs[0]
	var last_z := rib_zs[rib_zs.size() - 1]
	var xf := roundi(maxf(3.5, float(half_beam) * sqrt(maxf(0.18, 1.0 - pow(float(first_z) / float(half_len - 3), 2.0) * 0.72))))
	var xl := roundi(maxf(3.5, float(half_beam) * sqrt(maxf(0.18, 1.0 - pow(float(last_z) / float(half_len - 3), 2.0) * 0.72))))
	for side: int in [-1, 1]:
		c.line6(Vector3i(side * xl, 10, last_z), Vector3i(0, 10, bow_z + 3), plk_g, 0, 0)
		c.line6(Vector3i(side * xl, 18, last_z), Vector3i(0, 19, bow_z + 5), dark_g, 0, 0)
		c.line6(Vector3i(side * xf, 10, first_z), Vector3i(side * 5, 10, stern_z), plk_g, 0, 0)
		c.line6(Vector3i(side * xf, 18, first_z), Vector3i(side * 6, 17, stern_z), dark_g, 0, 0)

	# Iron keel shoe plate on prow
	c.box_g(Vector3i(-1, 6, bow_z + 2), Vector3i(1, 9, bow_z + 3), iron_g, 0)

	c.anchors[&"hull"] = c.lp(0, 12, 0)
	c.use_points.append(c.lp(0, 0, half_len + 6))
	return c.result(&"shipyard_slipway")


# ===================================================================== 4. butcher_gantry

## Timber butcher's hanging gantry frame with iron rail, hooked market cuts, stone wash gutter,
## and grounded front (+Z) oak chopping block with embedded iron cleaver.
static func butcher_gantry(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"wood"])
	var st_g := c.grp(&"stone", [&"cobble", &"ashlar", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var meat_g := c.grp(&"meat", [&"meat", &"brick", &"rpaint"])
	var bone_g := c.grp(&"bone", [&"bone", &"linen"])

	# Grounded stone wash-down slab & shallow drainage channel (lz = -5..6)
	c.box_stone(Vector3i(-11, -2, -5), Vector3i(11, -1, 6), st_g)
	# Heavy braced timber gantry posts (lx = -9..-8 and +8..+9, lz = -3..-2, y = 0..27)
	c.box_t(Vector3i(-9, 0, -3), Vector3i(-8, 27, -2), true, tim_g)
	c.box_t(Vector3i(8, 0, -3), Vector3i(9, 27, -2), true, tim_g)
	# Diagonal knee braces & timber top cross-beam
	c.line6(Vector3i(-8, 19, -3), Vector3i(-4, 25, -3), tim_g, 0, 0)
	c.line6(Vector3i(8, 19, -3), Vector3i(4, 25, -3), tim_g, 0, 0)
	c.box_t(Vector3i(-10, 26, -3), Vector3i(10, 28, -2), false, tim_g)
	# Suspended wrought-iron hanging bar directly under beam (y = 24..25)
	c.put_g(-7, 25, -2, iron_g, 0)
	c.put_g(7, 25, -2, iron_g, 0)
	c.box_g(Vector3i(-7, 24, -2), Vector3i(7, 24, -2), iron_g, 1)

	# 3 cured meat joints hanging cleanly on iron hooks (100% 6-connected down from y = 24!)
	for hx: int in [-4, 0, 4]:
		c.box_g(Vector3i(hx, 21, -2), Vector3i(hx, 23, -2), iron_g, 0)
		var mh := 6 if hx == 0 else 5
		c.box_g(Vector3i(hx - 1, 21 - mh, -3), Vector3i(hx + 1, 20, -1), meat_g, 0 if hx == 0 else 1)
		c.put_g(hx, 20, -2, bone_g, 0)

	# Grounded heavy oak butcher's chopping block stump & iron cleaver in front (+Z, lz = 2..6)
	c.box_t(Vector3i(-4, 0, 2), Vector3i(3, 10, 6), true, tim_g)
	c.box_g(Vector3i(-4, 11, 2), Vector3i(3, 11, 6), plk_g, 1)
	# Cleaver blade embedded cleanly into top of block + wooden handle
	c.box_g(Vector3i(0, 12, 3), Vector3i(2, 14, 3), iron_g, 1)
	c.box_t(Vector3i(2, 13, 4), Vector3i(2, 13, 6), false, tim_g)
	# Small wooden salt/herb curing tub on -X side
	c.box_t(Vector3i(-9, 0, 2), Vector3i(-6, 6, 5), true, plk_g)
	c.box_g(Vector3i(-9, 2, 2), Vector3i(-6, 2, 5), iron_g, 0)

	c.anchors[&"gantry"] = c.lp(0, 12, 3)
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"butcher_gantry")


# ===================================================================== 5. tanning_vat_row

## Three sunken timber-curbed oak-bark tanning vats filled with dark liquor, walkable front (+Z)
## timber duckboard, angled fleshing beam horse, and back (-Z) stretched hide drying frames.
static func tanning_vat_row(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var st_g := c.grp(&"stone", [&"cobble", &"ashlar", &"stone"])
	var liq_a := c.grp(&"mud", [&"mud", &"bark", &"ddirt"])
	var liq_b := c.grp(&"ale", [&"ale", &"clay", &"mud"])
	var hide_a := c.grp(&"clay", [&"clay", &"sand", &"oak"])
	var hide_b := c.grp(&"sand", [&"sand", &"canvas", &"ochre"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])

	# Grounded stone & timber pit surround (lx = -14..14, lz = -5..7, y = -2..3)
	for lz in range(-5, 5):
		for lx in range(-14, 15):
			var on_rim := lz == -5 or lz == 4 or lx == -14 or lx == 14 or absi(lx + 5) == 0 or absi(lx - 5) == 0
			for y in range(-2, 4):
				if y == -2 or on_rim:
					c.put_stone(lx, y, lz, st_g) if y < 2 else c.put_g(lx, y, lz, tim_g, 0)
				elif y <= 2:
					var pit := 0 if lx < -5 else (1 if lx < 5 else 2)
					var lg: StringName = liq_b if pit == 1 else liq_a
					c.put_g(lx, y, lz, lg, (lx + lz + pit) % 2)

	# Walkable front (+Z) slatted timber duckboard walkway (lz = 5..8, y = -1..0)
	c.box_g(Vector3i(-14, -1, 5), Vector3i(14, -1, 8), st_g, 0)
	for lx in range(-13, 14):
		if posmod(lx, 3) != 0:
			c.box_g(Vector3i(lx, 0, 5), Vector3i(lx, 0, 8), plk_g, 1)

	# Twin back (-Z) stretched leather hide drying frames (lx = -12..-2 and +2..+12, lz = -9..-7)
	for fidx in 2:
		var fx0 := -12 if fidx == 0 else 2
		var fx1 := -2 if fidx == 0 else 12
		var hg: StringName = hide_a if fidx == 0 else hide_b
		c.box_t(Vector3i(fx0, -1, -8), Vector3i(fx0 + 1, 20, -7), true, tim_g)
		c.box_t(Vector3i(fx1 - 1, -1, -8), Vector3i(fx1, 20, -7), true, tim_g)
		c.box_t(Vector3i(fx0, 19, -8), Vector3i(fx1, 20, -7), false, tim_g)
		c.box_t(Vector3i(fx0, 4, -8), Vector3i(fx1, 5, -7), false, tim_g)
		# Stretched hide laced to frame via rope corners (100% 6-connected!)
		c.box_g(Vector3i(fx0 + 2, 6, -8), Vector3i(fx1 - 2, 18, -8), hg, fidx)
		for rx: int in [fx0 + 1, fx1 - 1]:
			c.put_g(rx, 8, -8, rope_g, 0)
			c.put_g(rx, 16, -8, rope_g, 0)
		c.put_g((fx0 + fx1) / 2, 5, -8, rope_g, 1)
		c.put_g((fx0 + fx1) / 2, 18, -8, rope_g, 1)

	# Sloped oak currier's fleshing beam horse at +X front edge
	c.box_t(Vector3i(11, 0, 6), Vector3i(13, 8, 7), true, tim_g)
	c.line6(Vector3i(12, 8, 6), Vector3i(12, 1, 10), plk_g, 0, 1)

	c.anchors[&"vats"] = c.lp(0, 3, 0)
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"tanning_vat_row")


# ===================================================================== 6. dye_drying_frame

## Tall medieval textile tenter-frame draped with multi-colored matte dyed cloth bolts,
## paired with a grounded front (+Z) brick hearth ring & steaming iron dye cauldron.
static func dye_drying_frame(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var brk_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 11), 11), 8, 15)
	var frame_h: int = clampi(_safe_int(opts.get("height", 28), 28), 22, 32)
	var dye_pal: Array[StringName] = [
		c.grp(&"rug", [&"rug", &"rpaint"]),
		c.grp(&"dpaint", [&"dpaint", &"quilt"]),
		c.grp(&"quilt", [&"quilt", &"rug"]),
		c.grp(&"rpaint", [&"rpaint", &"rug"]),
	]

	# Grounded timber tenter-frame uprights & side buttress feet (lz = -3..-2)
	c.box_t(Vector3i(-half_w, -1, -3), Vector3i(-half_w + 1, frame_h, -2), true, tim_g)
	c.box_t(Vector3i(half_w - 1, -1, -3), Vector3i(half_w, frame_h, -2), true, tim_g)
	c.box_t(Vector3i(-half_w, 0, -5), Vector3i(-half_w + 1, 2, 0), false, tim_g)
	c.box_t(Vector3i(half_w - 1, 0, -5), Vector3i(half_w, 2, 0), false, tim_g)
	# Upper & mid horizontal tenter crossbars
	c.box_t(Vector3i(-half_w - 1, frame_h - 1, -3), Vector3i(half_w + 1, frame_h, -2), false, tim_g)
	c.box_t(Vector3i(-half_w, 12, -3), Vector3i(half_w, 13, -2), false, tim_g)

	# 3 draped dyed wool/cloth panels hanging cleanly from top bar (strictly matte non-swaying!)
	var n_panels := 3
	var inner_w := half_w * 2 - 4
	var pw := maxi(3, (inner_w - 2) / n_panels)
	for pi in n_panels:
		var px0 := -half_w + 2 + pi * (pw + 1)
		var px1 := mini(half_w - 2, px0 + pw - 1)
		var cg: StringName = dye_pal[posmod(c.seed_val + pi, dye_pal.size())]
		var shade_i := posmod(c.seed_val + pi * 2, 3)
		var bot_y := 6 + (pi % 2) * 3
		for y in range(bot_y, frame_h + 1):
			for lx in range(px0, px1 + 1):
				c.put_g(lx, y, -1, cg, shade_i)
				if y >= frame_h - 1:
					c.put_g(lx, y, -2, cg, shade_i)
					c.put_g(lx, y, -3, cg, shade_i)
				if y >= bot_y + 2 and y <= frame_h - 1:
					c.put_g(lx, y, -4, cg, shade_i)

	# Front (+Z) grounded circular brick dye-boiler hearth & brimming iron cauldron (lz = 3..9)!
	var cz := 6
	for y in range(-1, 5):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= 4.3:
					if y <= 0 or d >= 2.6:
						if y >= 1 and y <= 2 and dz >= 2 and absi(dx) <= 1:
							c.put_g(dx, y, cz + dz, emb_g, 0)
						else:
							c.put_brick(dx, y, cz + dz, brk_g)
					elif y == 1:
						c.put_g(dx, y, cz + dz, emb_g, 0)
	# Iron dye cauldron seated on brick hearth (y = 5..10) brimming with rich dye color!
	var liq_g: StringName = dye_pal[posmod(c.seed_val, dye_pal.size())]
	for y in range(5, 11):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= 4.1:
					if y == 5 or d >= 2.9:
						c.put_g(dx, y, cz + dz, iron_g, 0 if y < 10 else 1)
					elif y <= 9:
						c.put_g(dx, y, cz + dz, liq_g, 0)
	# Wooden stirring paddle resting against cauldron rim
	c.line6(Vector3i(2, 9, cz), Vector3i(5, 16, cz + 2), tim_g, 0, 0)

	c.anchors[&"dye_vat"] = c.lp(0, 10, cz)
	c.anchors[&"light"] = {pos = c.lp(0, 4, cz + 4), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, cz + 8))
	return c.result(&"dye_drying_frame")


# ===================================================================== 7. jacquard_loom

## Medieval four-poster oak broadloom with warp roller, stretched linen warp & woven patterned cloth,
## overhead castle frame, and integrated front (+Z) weaver's bench.
static func jacquard_loom(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"wood"])
	var warp_g := c.grp(&"linen", [&"linen", &"canvas"])
	var cloth_g := c.grp(&"rug", [&"rug", &"quilt", &"rpaint"])
	var gold_g := c.grp(&"gold", [&"gold", &"straw"])

	# Four oak corner posts & lower ground tie-rails (lx = -9..9, lz = -6..5, y = 0..23)
	for sx: int in [-9, 8]:
		for sz: int in [-6, 4]:
			c.box_t(Vector3i(sx, -1, sz), Vector3i(sx + 1, 23, sz + 1), true, tim_g)
	c.box_t(Vector3i(-9, 1, -6), Vector3i(-8, 2, 5), false, tim_g)
	c.box_t(Vector3i(8, 1, -6), Vector3i(9, 2, 5), false, tim_g)
	c.box_t(Vector3i(-9, 22, -6), Vector3i(9, 23, -5), false, tim_g)
	c.box_t(Vector3i(-9, 22, 4), Vector3i(9, 23, 5), false, tim_g)
	c.box_t(Vector3i(-9, 22, -6), Vector3i(-8, 23, 5), false, tim_g)
	c.box_t(Vector3i(8, 22, -6), Vector3i(9, 23, 5), false, tim_g)

	# Upper central jacquard/heddle castle beam & hanging harness shafts (y = 11..22, lz = -1..0)
	c.box_t(Vector3i(-9, 21, -1), Vector3i(9, 23, 0), false, tim_g)
	for lx in range(-7, 8, 3):
		c.box_g(Vector3i(lx, 11, -1), Vector3i(lx, 21, -1), plk_g, 1)
	c.box_t(Vector3i(-8, 13, 0), Vector3i(8, 14, 0), false, plk_g)

	# Rear (-Z) warp roller & front (+Z) cloth breast beam (y = 10..11)
	c.box_t(Vector3i(-8, 9, -6), Vector3i(8, 11, -5), false, plk_g)
	c.box_t(Vector3i(-8, 9, 4), Vector3i(8, 11, 5), false, plk_g)
	# Stretched linen warp threads (-Z half) & rich patterned woven tapestry (+Z half) at y = 11!
	for lx in range(-7, 8):
		for lz in range(-5, 0):
			if lx % 2 == 0 or lz == -5 or lz == -1:
				c.put_g(lx, 11, lz, warp_g, 0)
		for lz in range(0, 5):
			var pat := posmod(lx + lz, 4) == 0
			c.put_g(lx, 11, lz, gold_g if pat else cloth_g, posmod(lx / 3 + c.seed_val, 3))
	# Woven cloth draping cleanly down front breast beam (lz = 5, y = 5..11)
	c.box_g(Vector3i(-7, 5, 5), Vector3i(7, 10, 5), cloth_g, posmod(c.seed_val, 3))

	# Foot treadles grounded at floor level (y = 1..2, lz = -2..3)
	for tx: int in [-3, 0, 3]:
		c.box_t(Vector3i(tx, 1, -3), Vector3i(tx + 1, 1, 3), false, plk_g)
		c.box_t(Vector3i(tx, 0, -3), Vector3i(tx + 1, 1, -2), true, tim_g)

	# Integrated grounded front (+Z) weaver's bench (lz = 7..10, y = 0..6)
	c.box_t(Vector3i(-7, 0, 7), Vector3i(-6, 5, 10), true, tim_g)
	c.box_t(Vector3i(6, 0, 7), Vector3i(7, 5, 10), true, tim_g)
	c.box_t(Vector3i(-8, 6, 7), Vector3i(8, 7, 10), false, plk_g)

	c.anchors[&"loom"] = c.lp(0, 11, 2)
	c.use_points.append(c.lp(0, 0, 14))
	return c.result(&"jacquard_loom")


# ===================================================================== 8. potter_wheel_kiln

## Domed brick potter's bottle kiln with glowing firebox (+Z), paired on a shared stone plinth
## with a wooden kick-wheel throwing bench & terracotta pot drying rack.
static func potter_wheel_kiln(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var brk_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"stone"])
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var tim_g := c.grp(&"timber", [&"oak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var pot_g := c.grp(&"pot", [&"pot", &"clay", &"brick"])
	var clay_g := c.grp(&"clay", [&"clay", &"pot"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var char_g := c.grp(&"char", [&"char", &"dark"])
	var rad: int = clampi(_safe_int(opts.get("radius", 9), 9), 7, 13)
	var dome_h: int = clampi(_safe_int(opts.get("dome_h", 18), 18), 14, 24)
	var flue_h: int = clampi(_safe_int(opts.get("flue_h", 12), 12), 8, 22)

	# Grounded shared stone yard pad beneath kiln (-Z) and potter's wheel (+Z)
	c.box_stone(Vector3i(-rad - 2, -2, -rad - 2), Vector3i(rad + 2, -1, rad + 12), st_g)

	# Brick beehive updraft kiln centered at (0, 0, -2)
	var kz := -2
	for y in range(0, dome_h + 1):
		var t := float(y) / float(dome_h)
		var r_out := maxf(4.2, float(rad) * sqrt(maxf(0.20, 1.0 - t * t * 0.78)))
		var r_in := maxf(1.8, r_out - 2.6)
		for dz in range(-rad - 1, rad + 2):
			for dx in range(-rad - 1, rad + 2):
				var d := Vector2(float(dx), float(dz)).length()
				if d > r_out:
					continue
				var arch_h := 7 - (absi(dx) * absi(dx)) / 4
				var in_mouth := dz >= 2 and absi(dx) <= 2 and y >= 1 and y <= arch_h
				if in_mouth:
					if y == 1 and dz <= rad - 1:
						c.put_g(dx, y, kz + dz, emb_g if (dx + dz) % 2 == 0 else char_g, 0)
					continue
				if y == 0:
					c.put_brick(dx, 0, kz + dz, brk_g)
				elif d >= r_in:
					var band := (y == 6 or y == 12) and d >= r_out - 1.0
					if band:
						c.put_g(dx, y, kz + dz, iron_g, 0)
					else:
						c.put_brick(dx, y, kz + dz, brk_g)
				elif y == 1:
					c.put_g(dx, 1, kz + dz, emb_g if d <= 3.5 else char_g, 0)
	# Tapered kiln chimney flue crown
	for dy in range(1, flue_h + 1):
		var y := dome_h + dy
		var r_f := 4.0 if dy < flue_h - 1 else 4.7
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= r_f and d >= 1.8:
					c.put_brick(dx, y, kz + dz, brk_g)

	# Front (+Z, -X) oak potter's kick-wheel frame & wet clay vessel on wheelhead (lx = -8..-2, lz = rad+2..rad+9)
	var wz := rad + 5
	c.box_t(Vector3i(-8, 0, wz - 3), Vector3i(-7, 9, wz - 2), true, tim_g)
	c.box_t(Vector3i(-3, 0, wz - 3), Vector3i(-2, 9, wz - 2), true, tim_g)
	c.box_t(Vector3i(-8, 0, wz + 2), Vector3i(-7, 9, wz + 3), true, tim_g)
	c.box_t(Vector3i(-3, 0, wz + 2), Vector3i(-2, 9, wz + 3), true, tim_g)
	c.box_t(Vector3i(-8, 9, wz - 3), Vector3i(-2, 10, wz + 3), false, plk_g)
	# Kick flywheel below + vertical iron spindle + spinning wet clay vase on top!
	c.box_t(Vector3i(-7, 2, wz - 2), Vector3i(-3, 3, wz + 2), false, tim_g)
	c.box_g(Vector3i(-5, 0, wz), Vector3i(-5, 11, wz), iron_g, 1)
	c.box_g(Vector3i(-6, 11, wz - 1), Vector3i(-4, 14, wz + 1), clay_g, 1)
	c.put_g(-5, 14, wz, char_g, 0)

	# Front (+Z, +X) grounded timber drying shelf stacked with terracotta amphorae (lx = 2..9, lz = rad+3..rad+8)
	c.box_t(Vector3i(2, 0, wz - 2), Vector3i(3, 14, wz + 2), true, tim_g)
	c.box_t(Vector3i(8, 0, wz - 2), Vector3i(9, 14, wz + 2), true, tim_g)
	c.box_t(Vector3i(2, 6, wz - 2), Vector3i(9, 6, wz + 2), false, plk_g)
	c.box_t(Vector3i(2, 13, wz - 2), Vector3i(9, 13, wz + 2), false, plk_g)
	for sy: int in [7, 14]:
		for px: int in [4, 7]:
			c.box_g(Vector3i(px - 1, sy, wz - 1), Vector3i(px, sy + 3, wz), pot_g, (px + sy) % 2)

	c.anchors[&"kiln"] = c.lp(0, 4, kz + rad)
	c.anchors[&"light"] = {pos = c.lp(0, 5, kz + rad + 1), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, wz + 7))
	return c.result(&"potter_wheel_kiln")


# ===================================================================== 9. glass_glory_hole

## Roaring domed brick glassblowing glory-hole furnace with tall tapering cone flue,
## molten gather mouth (+Z), iron blowpipe yoke, stone marver slab, and colored blown glass rack.
static func glass_glory_hole(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var brk_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"stone"])
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var hot_g := c.grp(&"hot", [&"hot", &"ember", &"lamp"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var glass_g := c.grp(&"stained", [&"stained", &"potion", &"pane"])
	var tim_g := c.grp(&"timber", [&"oak", &"wood"])
	var rad: int = clampi(_safe_int(opts.get("radius", 9), 9), 7, 12)
	var flue_top: int = clampi(_safe_int(opts.get("flue_top", 38), 38), 28, 64)

	# Grounded fire-brick apron (lx = -rad-2..rad+7, lz = -rad-2..rad+7)
	c.box_stone(Vector3i(-rad - 2, -2, -rad - 2), Vector3i(rad + 7, -1, rad + 7), st_g)

	# Cylindrical furnace firebox (y = 0..15) tapering into tall brick glass-cone (y = 16..flue_top)!
	for y in range(0, flue_top + 1):
		var r_out: float
		if y <= 14:
			r_out = float(rad)
		else:
			var t := float(y - 14) / float(maxi(1, flue_top - 14))
			r_out = maxf(3.8, lerpf(float(rad), 4.0, t))
		var r_in := maxf(1.8, r_out - 2.6)
		var ri := ceili(r_out)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d > r_out:
					continue
				# Blazing glory-hole gather arch on +Z (y = 5..11, dx = -3..3) & ash pit below (y = 1..3)
				var in_glory := dz >= 2 and absi(dx) <= 3 and y >= 5 and y <= (11 - absi(dx) / 2)
				var in_ash := dz >= 2 and absi(dx) <= 2 and y >= 1 and y <= 3
				if in_glory:
					if dz <= 4:
						c.put_g(dx, y, dz, hot_g if y >= 7 else emb_g, (dx + y) % 2)
					continue
				if in_ash:
					if y == 1:
						c.put_g(dx, y, dz, emb_g, 1)
					continue
				if y == 0 or d >= r_in:
					var hoop := (y == 4 or y == 13 or y == 22) and d >= r_out - 1.0
					if hoop:
						c.put_g(dx, y, dz, iron_g, 0)
					else:
						c.put_brick(dx, y, dz, brk_g)
				elif y <= 6:
					c.put_g(dx, y, dz, hot_g if y >= 5 else emb_g, 0)

	# Grounded wrought-iron blowpipe rest yoke in front (+Z) of glory hole with glowing gather tip!
	c.box_g(Vector3i(-3, 0, rad + 3), Vector3i(-3, 7, rad + 3), iron_g, 0)
	c.box_g(Vector3i(3, 0, rad + 3), Vector3i(3, 7, rad + 3), iron_g, 0)
	c.box_g(Vector3i(-3, 7, rad + 3), Vector3i(3, 7, rad + 3), iron_g, 1)
	# Blowpipe rod spanning cleanly from yoke back into the furnace sill (6-connected!)
	c.box_g(Vector3i(0, 8, rad - 1), Vector3i(0, 8, rad + 6), iron_g, 1)
	c.put_g(0, 8, rad - 2, hot_g, 1)

	# Side (+X) stone marver rolling table & colored blown-glass cooling shelf (lx = rad+1..rad+6)
	var mx := rad + 3
	c.box_stone(Vector3i(mx - 2, 0, -4), Vector3i(mx + 2, 9, 4), st_g)
	c.box_g(Vector3i(mx - 2, 10, -4), Vector3i(mx + 2, 10, 4), iron_g, 1)
	# Gleaming colored glass vessels cooling along the marver slab!
	for gi in 4:
		var gz := -3 + gi * 2
		c.box_g(Vector3i(mx - 1, 11, gz), Vector3i(mx, 13, gz + 1), glass_g, gi)
	c.box_t(Vector3i(mx - 2, 0, 5), Vector3i(mx + 2, 6, 7), false, tim_g)

	c.anchors[&"furnace"] = c.lp(0, 8, rad + 1)
	c.anchors[&"light"] = {pos = c.lp(0, 9, rad + 3), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, rad + 10))
	return c.result(&"glass_glory_hole")


# ===================================================================== 10. cooper_cask_rack

## Cooper's barrel-trussing cresset brazier, half-hooped oak cask on a cradle, and a grounded
## two-tier timber stillage rack stacked with iron-banded barrels & seasoning staves.
static func cooper_cask_rack(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"oak", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var emb_g := c.grp(&"ember", [&"ember", &"hot", &"lamp"])
	var st_g := c.grp(&"stone", [&"cobble", &"ashlar", &"stone"])

	# Grounded back (-Z) heavy timber two-tier barrel stillage rack (lx = -11..11, lz = -6..-1)
	c.box_t(Vector3i(-11, -1, -6), Vector3i(-10, 15, -1), true, tim_g)
	c.box_t(Vector3i(10, -1, -6), Vector3i(11, 15, -1), true, tim_g)
	c.box_t(Vector3i(-11, 1, -6), Vector3i(11, 2, -5), false, tim_g)
	c.box_t(Vector3i(-11, 1, -2), Vector3i(11, 2, -1), false, tim_g)
	c.box_t(Vector3i(-11, 11, -6), Vector3i(11, 12, -5), false, tim_g)
	c.box_t(Vector3i(-11, 11, -2), Vector3i(11, 12, -1), false, tim_g)

	# 4 horizontal iron-hooped oak casks resting cleanly on lower (y=2..8) & upper (y=12..18) rails!
	for tier_y: int in [2, 12]:
		for bx: int in [-6, 4]:
			for dz in range(-6, 0):
				for dy in range(0, 7):
					for dx in range(-3, 4):
						var bulge := 3.3 if (dz >= -4 and dz <= -2) else 2.8
						if Vector2(float(dx), float(dy - 3)).length() <= bulge:
							var hoop := dz == -5 or dz == -2
							c.put_g(bx + dx, tier_y + dy, dz, iron_g if hoop else plk_g, 0 if hoop else (dx + dy) % 2)

	# Front (+Z, -X) iron stave-steaming cresset brazier on stone hearth pad (lx = -9..-5, lz = 3..7)
	c.box_stone(Vector3i(-10, -1, 2), Vector3i(-4, 0, 8), st_g)
	c.box_g(Vector3i(-8, 1, 4), Vector3i(-6, 5, 6), iron_g, 0)
	c.box_g(Vector3i(-7, 2, 5), Vector3i(-7, 6, 5), emb_g, 0)

	# Front (+Z, +X) upright cask in progress with flared oak staves & iron hoop bands (lx = 2..8, lz = 3..8)
	var cx := 5
	var cz := 5
	for y in range(0, 10):
		var rad := 3.2 if (y >= 3 and y <= 6) else 2.7
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= rad and (y == 0 or d >= rad - 1.3):
					var hoop := y == 2 or y == 7
					c.put_g(cx + dx, y, cz + dz, iron_g if hoop else plk_g, 0 if hoop else (dx + dz) % 2)

	c.anchors[&"cask"] = c.lp(cx, 6, cz)
	c.anchors[&"light"] = {pos = c.lp(-7, 7, 5), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 11))
	return c.result(&"cooper_cask_rack")


# ===================================================================== 11. goldsmith_vault

## Reinforced dressed-ashlar & riveted-iron goldsmith strongbox vault alcove with ajar iron gate,
## stacked gold bullion ingots, and front (+Z) jeweller's brass assay desk & scales.
static func goldsmith_vault(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"ochre"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var gem_g := c.grp(&"stained", [&"stained", &"potion", &"rpaint"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var rug_g := c.grp(&"rug", [&"rpaint", &"rug"])

	# Grounded reinforced ashlar & iron vault box (lx = -9..9, lz = -7..1, y = -1..22)
	c.box_stone(Vector3i(-9, -1, -7), Vector3i(9, 0, 2), st_g)
	c.box_stone(Vector3i(-9, 1, -7), Vector3i(9, 22, -5), st_g)
	c.box_stone(Vector3i(-9, 1, -7), Vector3i(-7, 22, 1), st_g)
	c.box_stone(Vector3i(7, 1, -7), Vector3i(9, 22, 1), st_g)
	c.box_stone(Vector3i(-9, 19, -7), Vector3i(9, 22, 1), st_g)
	# Riveted iron lintel & jamb framing around vault opening (lx = -6..6, y = 1..18, lz = 1)
	c.box_g(Vector3i(-7, 1, 1), Vector3i(-6, 19, 1), iron_g, 0)
	c.box_g(Vector3i(6, 1, 1), Vector3i(7, 19, 1), iron_g, 0)
	c.box_g(Vector3i(-7, 18, 1), Vector3i(7, 19, 1), iron_g, 1)
	# Left locked barred iron vault leaf (-6..0) & right heavy riveted vault door swung open (+Z)!
	for lx in range(-5, 1):
		for y in range(1, 18):
			if lx % 2 == 0 or y == 1 or y == 9 or y == 17:
				c.put_g(lx, y, 1, iron_g, 0 if y != 9 else 1)
	c.box_g(Vector3i(6, 1, 1), Vector3i(6, 17, 6), iron_g, 0)
	c.put_g(5, 9, 4, brass_g, 1)  # brass lock plate

	# Interior stone treasury shelves loaded with gleaming gold bullion bars & chalices!
	c.box_stone(Vector3i(-6, 6, -4), Vector3i(6, 6, -1), st_g)
	c.box_stone(Vector3i(-6, 12, -4), Vector3i(6, 12, -1), st_g)
	for sy: int in [1, 7, 13]:
		for gx: int in [-4, 0, 3]:
			c.box_g(Vector3i(gx, sy, -4), Vector3i(gx + 2, sy + 2, -2), gold_g, (gx + sy) % 2)
		c.put_g(-1, sy + 1, -3, gem_g, sy % 4)

	# Front (+Z, -X) jeweller's assay desk draped in velvet cloth with brass balance scales!
	c.box_t(Vector3i(-9, 0, 4), Vector3i(-1, 9, 9), false, tim_g)
	c.box_g(Vector3i(-8, 10, 5), Vector3i(-2, 10, 8), rug_g, 0)
	# Brass balance scales on desk
	c.box_g(Vector3i(-5, 11, 6), Vector3i(-5, 15, 6), brass_g, 1)
	c.box_g(Vector3i(-7, 15, 6), Vector3i(-3, 15, 6), brass_g, 1)
	c.box_g(Vector3i(-7, 13, 6), Vector3i(-7, 14, 6), gold_g, 1)
	c.box_g(Vector3i(-3, 13, 6), Vector3i(-3, 14, 6), gold_g, 1)
	c.put_g(-3, 11, 7, gem_g, 1)

	c.anchors[&"vault"] = c.lp(0, 6, -2)
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"goldsmith_vault")


# ===================================================================== 12. bowyer_tiller_bench

## Bowyer's oak tillering post with strung curved longbow, drawknife shave-horse bench,
## bundled yew stave rack, and a bright painted concentric straw archery target butt (+X/+Z).
static func bowyer_tiller_bench(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"wood"])
	var yew_g := c.grp(&"rpaint", [&"clay", &"oak", &"wood"])
	var rope_g := c.grp(&"rope", [&"rope", &"linen"])
	var straw_g := c.grp(&"straw", [&"straw", &"ochre"])
	var white_g := c.grp(&"whitewash", [&"whitewash", &"linen"])
	var red_g := c.grp(&"rpaint", [&"rpaint", &"rug"])
	var gold_g := c.grp(&"gold", [&"gold", &"cheese", &"straw"])

	# Grounded oak tillering tree post & notched cradle (lx = -6..-5, lz = -4..-3, y = -1..22)
	c.box_t(Vector3i(-8, -1, -6), Vector3i(-3, 1, -1), false, tim_g)
	c.box_t(Vector3i(-6, 1, -4), Vector3i(-5, 22, -3), true, tim_g)
	# Strung curved yew longbow resting across top of tillering tree (6-connected arc + bowstring!)
	c.line6(Vector3i(-14, 15, -3), Vector3i(-10, 21, -3), yew_g, 0, 0)
	c.line6(Vector3i(-10, 21, -3), Vector3i(-1, 21, -3), yew_g, 0, 0)
	c.line6(Vector3i(-1, 21, -3), Vector3i(3, 15, -3), yew_g, 0, 0)
	# Drawn taut bowstring pulled down to notch at y = 11 on the tillering post!
	c.line6(Vector3i(-14, 15, -3), Vector3i(-6, 11, -3), rope_g, 0, 0)
	c.line6(Vector3i(3, 15, -3), Vector3i(-5, 11, -3), rope_g, 0, 0)

	# Grounded oak shave-horse / fletching bench in front (+Z, lx = -11..-2, lz = 2..7)
	c.box_t(Vector3i(-10, 0, 2), Vector3i(-9, 8, 7), true, tim_g)
	c.box_t(Vector3i(-4, 0, 2), Vector3i(-3, 8, 7), true, tim_g)
	c.box_t(Vector3i(-11, 8, 2), Vector3i(-2, 9, 7), false, plk_g)
	c.box_g(Vector3i(-9, 10, 4), Vector3i(-4, 10, 5), yew_g, 1)  # stave being shaped

	# Iconic painted circular straw archery target butt on timber tripod (+X/+Z, lx = 4..12, lz = 1..7)
	var tx := 8
	var tz := 4
	# Tripod legs grounded from y = 0..17
	c.line6(Vector3i(tx - 4, 0, tz + 2), Vector3i(tx, 17, tz - 1), tim_g, 0, 0)
	c.line6(Vector3i(tx + 4, 0, tz + 2), Vector3i(tx, 17, tz - 1), tim_g, 0, 0)
	c.line6(Vector3i(tx, 0, tz - 4), Vector3i(tx, 17, tz - 1), tim_g, 0, 0)
	# Concentric straw boss disk (centered at (tx, 11, tz), radius 5 -> bullseye facing +Z!)
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var d := Vector2(float(dx), float(dy)).length()
			if d <= 5.2:
				c.put_g(tx + dx, 11 + dy, tz - 1, straw_g, 0)
				c.put_g(tx + dx, 11 + dy, tz, straw_g, 1)
				var face_g := gold_g if d <= 1.3 else (red_g if d <= 2.7 else (white_g if d <= 4.0 else straw_g))
				c.put_g(tx + dx, 11 + dy, tz + 1, face_g, 0)

	c.anchors[&"bench"] = c.lp(-6, 9, 5)
	c.anchors[&"target"] = c.lp(tx, 11, tz + 1)
	c.use_points.append(c.lp(-5, 0, 11))
	return c.result(&"bowyer_tiller_bench")


# ===================================================================== 13. quarry_derrick_step

## Heavy timber & iron A-frame quarry jib derrick crane anchored on a stepped cut-ashlar plinth,
## with angled boom projecting +Z, winch windlass, and hoist rope lowering onto a cut ashlar block.
static func quarry_derrick_step(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"granite", &"ashlar", &"cobble", &"stone"])
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])
	var mast_h: int = clampi(_safe_int(opts.get("mast_h", 34), 34), 26, 44)
	var jib_z: int = clampi(_safe_int(opts.get("jib_reach", 14), 14), 10, 18)

	# Stepped quarried ashlar foundation pier & rear counterweight stone crib (lz = -11..3)
	c.box_stone(Vector3i(-8, -2, -11), Vector3i(8, 2, 3), st_g)
	c.box_stone(Vector3i(-6, 3, -10), Vector3i(6, 6, -4), st_g)

	# Heavy braced vertical oak mast (lx = -1..1, lz = -1..1, y = 2..mast_h)
	c.box_t(Vector3i(-1, 2, -1), Vector3i(1, mast_h, 1), true, tim_g)
	# Twin angled backstay struts anchoring mast top down to rear counterweight stone crib!
	c.line6(Vector3i(-5, 6, -9), Vector3i(-1, mast_h - 4, -1), tim_g, 0, 0)
	c.line6(Vector3i(5, 6, -9), Vector3i(1, mast_h - 4, -1), tim_g, 0, 0)
	# Side stabilizing struts
	c.line6(Vector3i(-6, 2, 0), Vector3i(-1, 14, 0), tim_g, 1, 0)
	c.line6(Vector3i(6, 2, 0), Vector3i(1, 14, 0), tim_g, 1, 0)

	# Angled projecting jib boom reaching out +Z (y = 8 -> mast_h + 4, lz = 1 -> jib_z)
	c.line6(Vector3i(0, 8, 1), Vector3i(0, mast_h + 2, jib_z), tim_g, 0, 1)
	# Upper tension tie-rope from mast peak to jib tip (6-connected!)
	c.line6(Vector3i(0, mast_h, 1), Vector3i(0, mast_h + 2, jib_z), rope_g, 0, 0)
	# Iron pulley sheave at jib tip + vertical hoist rope descending continuously to cut ashlar block!
	c.box_g(Vector3i(-1, mast_h + 1, jib_z - 1), Vector3i(1, mast_h + 3, jib_z + 1), iron_g, 0)
	for y in range(7, mast_h + 2):
		c.put_g(0, y, jib_z, rope_g, y % 2)
	# Iron chain sling wrapped around freshly cut ashlar stone block grounded cleanly on quarry floor!
	c.box_g(Vector3i(-2, 6, jib_z - 2), Vector3i(2, 7, jib_z + 2), iron_g, 1)
	c.box_stone(Vector3i(-4, 0, jib_z - 4), Vector3i(4, 6, jib_z + 4), st_g)
	c.box_g(Vector3i(-4, 3, jib_z - 4), Vector3i(4, 3, jib_z + 4), iron_g, 0)

	# Winch drum & iron crank handles mounted behind mast (y = 8..10, lz = -4..-2)
	c.box_t(Vector3i(-5, 7, -4), Vector3i(5, 9, -2), false, tim_g)
	c.box_g(Vector3i(6, 8, -3), Vector3i(7, 11, -3), iron_g, 1)
	c.box_g(Vector3i(-7, 8, -3), Vector3i(-6, 11, -3), iron_g, 1)

	c.anchors[&"crane"] = c.lp(0, 7, jib_z)
	c.use_points.append(c.lp(0, 0, jib_z + 8))
	return c.result(&"quarry_derrick_step")


# ===================================================================== 14. dovecote_pigeonhole_drum

## Cylindrical coursed-stone dovecote columbarium drum with projecting rat-ledge string course,
## recessed pigeonhole nesting niches, conical cap roof, and timber flight lantern cupola.
static func dovecote_pigeonhole_drum(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"granite", &"stone"])
	var roof_g := c.grp(&"roof", [&"tile", &"slate", &"shingle", &"straw"])
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"wood"])
	var dark_g := c.grp(&"dark", [&"dark", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold", &"iron"])
	var rad: int = clampi(_safe_int(opts.get("radius", 11), 11), 8, 18)
	var drum_h: int = clampi(_safe_int(opts.get("drum_h", 26), 26), 18, 34)
	var standalone: bool = bool(opts.get("standalone", true))

	# Coursed stone cylindrical drum with thick hollow wall (r_in = rad - 3.0 -> 0 diagonal floaters!)
	for y in range(-2 if standalone else 0, drum_h + 1):
		var is_ledge := (y == drum_h / 2) or (y == drum_h)
		var r_out := float(rad) + (1.2 if is_ledge else 0.0)
		var r_in := maxf(3.0, float(rad) - 3.2)
		var ri := ceili(r_out)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d > r_out:
					continue
				# Low arched inspection doorway facing +Z (when standalone) -> clear +Z asymmetry!
				if standalone and dz >= 3 and absi(dx) <= 3 and y >= 0 and y <= (10 - absi(dx) / 2):
					continue
				if y <= -1 and standalone:
					c.put_stone(dx, y, dz, st_g)
				elif d >= r_in:
					# Recessed dark pigeonhole nesting pockets on inner wall + exterior flight holes near top!
					var ang_i := posmod(roundi(atan2(float(dz), float(dx)) * 12.0 / PI), 24)
					var inner_niche := d <= r_in + 1.2 and y >= 6 and y <= drum_h - 4 and posmod(y, 4) == 1 and posmod(ang_i, 2) == 0
					var outer_hole := d >= r_out - 1.1 and y >= drum_h - 8 and y <= drum_h - 3 and posmod(y, 4) == 0 and posmod(ang_i, 3) == 0
					if inner_niche or outer_hole:
						c.put_g(dx, y, dz, dark_g, 0)
					else:
						c.put_stone(dx, y, dz, st_g)
	# Projecting front (+Z) stone dovecote door hood & landing sill ledge (+Z asymmetry!)
	var front_z := rad + 1
	c.box_stone(Vector3i(-4, drum_h - 10, front_z), Vector3i(4, drum_h - 9, front_z + 2), st_g)
	if standalone:
		c.box_stone(Vector3i(-5, -1, front_z), Vector3i(5, 0, front_z + 3), st_g)
		c.box_stone(Vector3i(-4, 11, front_z), Vector3i(4, 12, front_z + 1), st_g)

	# Steep conical roof cap (y = drum_h + 1 .. drum_h + cap_h)
	var cap_h := maxi(10, rad + 3)
	for dy in range(1, cap_h + 1):
		var t := float(dy) / float(cap_h)
		var r_c := maxf(3.6, lerpf(float(rad) + 1.6, 3.6, t))
		var r_ci := maxf(1.8, r_c - 2.6)
		var ri := ceili(r_c)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= r_c and (dy <= 2 or d >= r_ci):
					c.put_g(dx, drum_h + dy, dz, roof_g, dy % 2)

	# Crowning octagonal timber-louvered pigeon flight lantern cupola & brass finial!
	var cy := drum_h + cap_h + 1
	for dy in range(0, 7):
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if absi(dx) == 3 and absi(dz) == 3:
					continue
				var post := absi(dx) >= 2 and absi(dz) >= 2
				var cap := dy == 0 or dy == 6
				if post or cap:
					c.put_g(dx, cy + dy, dz, tim_g if (post or dy == 0) else roof_g, 0)
				elif dy == 2 or dy == 4:
					if absi(dx) == 3 or absi(dz) == 3:
						c.put_g(dx, cy + dy, dz, dark_g, 0)
	c.box_g(Vector3i(-2, cy + 7, -2), Vector3i(2, cy + 8, 2), roof_g, 1)
	c.box_g(Vector3i(0, cy + 9, 0), Vector3i(0, cy + 12, 0), brass_g, 1)

	c.anchors[&"roost"] = c.lp(0, cy + 3, 0)
	c.use_points.append(c.lp(0, 0, rad + 7))
	return c.result(&"dovecote_pigeonhole_drum")


# ===================================================================== 15. salt_evaporation_pan

## Stepped twin coastal brine & crystal salt evaporation pans connected by a timber sluice gate,
## glistening with white salt crust ridges, wooden raking scraper, and conical harvested salt mound.
static func salt_evaporation_pan(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var tim_g := c.grp(&"timber", [&"oak", &"goak", &"wood"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var salt_g := c.grp(&"whitewash", [&"whitewash", &"linen"])
	var linen_g := c.grp(&"linen", [&"linen", &"whitewash", &"canvas"])
	var hx: int = clampi(_safe_int(opts.get("half_x", 13), 13), 9, 18)

	# Upper (-Z) brine settling basin (lz = -11..-2, rim y = -2..3, brine y = 0..2)
	for lz in range(-11, -1):
		for lx in range(-hx, hx + 1):
			var rim := absi(lx) >= hx - 1 or lz <= -10 or lz == -2
			for y in range(-2, 4):
				if y <= -1 or rim:
					c.put_stone(lx, y, lz, st_g) if y < 3 else c.put_g(lx, y, lz, tim_g, 0)
				elif y <= 2:
					var foam := y == 2 and (absi(lx) >= hx - 2 or posmod(lx + lz, 6) == 0)
					c.put_g(lx, y, lz, salt_g if foam else wat_g, 0 if foam else (lx + lz) % 2)

	# Timber brine sluice gate connecting upper settling basin to lower crystallizing pan (lx = -2..2, lz = -2..-1)
	c.box_t(Vector3i(-3, 0, -2), Vector3i(-2, 7, -1), true, tim_g)
	c.box_t(Vector3i(2, 0, -2), Vector3i(3, 7, -1), true, tim_g)
	c.box_t(Vector3i(-3, 6, -2), Vector3i(3, 7, -1), false, tim_g)
	c.box_g(Vector3i(-1, 1, -2), Vector3i(1, 2, 0), wat_g, 1)

	# Lower (+Z) bright crystalline salt evaporation pan (lz = -1..9, rim y = -2..2, white salt bed y = 0..1)
	for lz in range(-1, 10):
		for lx in range(-hx, hx + 1):
			var rim := absi(lx) >= hx - 1 or lz == 9
			for y in range(-2, 3):
				if y <= -1 or rim:
					c.put_stone(lx, y, lz, st_g) if y < 2 else c.put_g(lx, y, lz, tim_g, 0)
				elif y <= 1:
					var ridge := y == 1 and posmod(lx + hx, 4) <= 1
					c.put_g(lx, y, lz, salt_g if (y == 0 or ridge) else wat_g, 0 if ridge else 1)

	# Harvested gleaming conical salt crystal mound piled cleanly on front (+Z/+X) timber pad!
	var mx := hx - 5
	var mz := 5
	for dy in range(1, 6):
		var rad := 4.4 - float(dy) * 0.72
		var ri := ceili(rad)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				if Vector2(float(dx), float(dz)).length() <= rad:
					c.put_g(mx + dx, dy, mz + dz, salt_g if dy % 2 == 0 else linen_g, 0)

	# Wooden salt-raking scraper resting cleanly across -X rim
	c.box_t(Vector3i(-hx + 3, 1, 3), Vector3i(-hx + 7, 2, 3), false, tim_g)
	c.line6(Vector3i(-hx + 5, 2, 3), Vector3i(-hx + 5, 8, 9), tim_g, 1, 0)

	c.anchors[&"salt_pan"] = c.lp(0, 2, 4)
	c.use_points.append(c.lp(0, 0, 13))
	return c.result(&"salt_evaporation_pan")


# ===================================================================== 16. shanty_patch_lean_to

## Scrap-built slum lean-to shelter with crooked plank posts, patched mismatched roof
## (straw, shingle & canvas — 2 vox thick, 0 floaters), iron stovepipe, and scavenged crate/barrel.
static func shanty_patch_lean_to(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var wood_g := c.grp(&"wood", [&"wood", &"goak", &"oak"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var goak_g := c.grp(&"goak", [&"goak", &"dplank", &"wood"])
	var straw_g := c.grp(&"straw", [&"straw", &"reedthatch"])
	var shing_g := c.grp(&"shingle", [&"shingle", &"plank"])
	var can_g := c.grp(&"canvas", [&"canvas", &"linen"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var hw: int = clampi(_safe_int(opts.get("half_w", 9), 9), 6, 13)
	var hd: int = clampi(_safe_int(opts.get("half_d", 6), 6), 5, 9)
	var back_h: int = clampi(_safe_int(opts.get("back_h", 19), 19), 14, 28)
	var front_h: int = back_h + 6

	# Grounded packed-earth & scrap-plank floor base
	c.box_g(Vector3i(-hw, -1, -hd), Vector3i(hw, -1, hd), goak_g, 0)
	# 4 corner scavenged posts + back (-Z) & side (-X, +X) mismatched patched walls
	for sx: int in [-hw, hw]:
		c.box_t(Vector3i(sx, 0, -hd), Vector3i(sx, back_h, -hd), true, wood_g)
		c.box_t(Vector3i(sx, 0, hd), Vector3i(sx, front_h, hd), true, wood_g)
	for lx in range(-hw, hw + 1):
		for y in range(0, back_h):
			var patch := posmod((lx + hw) / 4 + y / 5 + c.seed_val, 3)
			var wg: StringName = plk_g if patch == 0 else (goak_g if patch == 1 else wood_g)
			c.put_g(lx, y, -hd, wg, patch % 2)
	for side_x: int in [-hw, hw]:
		for lz in range(-hd, hd + 1):
			var t := float(lz + hd) / float(hd * 2)
			var wy := roundi(lerpf(float(back_h), float(front_h), t))
			for y in range(0, wy):
				if side_x == hw and lz >= 1 and y >= 7 and y <= 13:
					continue  # small crooked side peephole
				var patch := posmod((lz + hd) / 3 + y / 4, 3)
				var wg: StringName = goak_g if patch == 0 else (plk_g if patch == 1 else wood_g)
				c.put_g(side_x, y, lz, wg, patch % 2)

	# Sloped 2-vox-thick patchwork roof (straw + shingle + matte canvas patches -> 100% 6-connected!)
	for lz in range(-hd - 1, hd + 2):
		var t := clampf(float(lz + hd + 1) / float(hd * 2 + 2), 0.0, 1.0)
		var ry := roundi(lerpf(float(back_h), float(front_h), t))
		for lx in range(-hw - 1, hw + 2):
			var sector := posmod((lx + hw + 3) / 5 + (lz + hd) / 4 + c.seed_val, 3)
			var rg: StringName = straw_g if sector == 0 else (shing_g if sector == 1 else can_g)
			c.put_g(lx, ry, lz, rg, sector % 2)
			c.put_g(lx, ry - 1, lz, plk_g, 1)

	# Front (+Z) tattered matte canvas flap valance on left side + rusty iron stovepipe on -X wall!
	c.box_g(Vector3i(-hw + 1, front_h - 6, hd), Vector3i(-2, front_h - 1, hd), can_g, 0)
	c.box_g(Vector3i(-hw - 1, 0, -2), Vector3i(-hw - 1, back_h + 10, -1), iron_g, 0)
	c.box_g(Vector3i(-hw - 2, back_h + 10, -2), Vector3i(-hw, back_h + 11, -1), iron_g, 1)

	# Scavenged front-right (+X/+Z) barrel & wooden crate
	c.box_t(Vector3i(hw - 4, 0, hd + 1), Vector3i(hw, 6, hd + 5), false, plk_g)
	c.box_g(Vector3i(hw - 4, 2, hd + 1), Vector3i(hw, 2, hd + 5), iron_g, 0)

	c.anchors[&"shelter"] = c.lp(0, 0, 0)
	c.use_points.append(c.lp(0, 0, hd + 7))
	return c.result(&"shanty_patch_lean_to")


# ===================================================================== 17. theatre_proscenium_stage

## Elevated timber Elizabethan/classical proscenium stage with front (+Z) entry steps,
## twin carved proscenium columns, gilded pediment arch, rich matte crimson curtains,
## painted scenic backdrop, and warm stage footlight lanterns.
static func theatre_proscenium_stage(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"oak", &"wood"])
	var curt_g := c.grp(&"rpaint", [&"rpaint", &"rug"])
	var rug_g := c.grp(&"rug", [&"rug", &"rpaint"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"ochre"])
	var back_g := c.grp(&"dpaint", [&"dpaint", &"whitewash", &"plast"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp"])
	var hw: int = clampi(_safe_int(opts.get("half_w", 15), 15), 11, 22)
	var stage_h: int = clampi(_safe_int(opts.get("stage_h", 6), 6), 4, 8)
	var arch_h: int = clampi(_safe_int(opts.get("arch_h", 28), 28), 22, 42)

	# Grounded elevated timber stage deck (lx = -hw..hw, lz = -8..8, y = -1..stage_h - 1)
	c.box_t(Vector3i(-hw, -1, -8), Vector3i(hw, stage_h - 2, 8), false, tim_g)
	c.box_g(Vector3i(-hw, stage_h - 1, -8), Vector3i(hw, stage_h - 1, 8), plk_g, -1)
	# Walkable central front (+Z) wooden apron steps (riser <= 4, lz = 9..12)
	c.box_t(Vector3i(-5, -1, 9), Vector3i(5, stage_h / 2 - 1, 12), false, plk_g)

	# Twin carved timber-and-gold proscenium piers (lx = ±(hw - 1), lz = 4..6, y = stage_h .. stage_h + arch_h)
	for sx: int in [-hw + 1, hw - 1]:
		c.box_t(Vector3i(sx - 1, stage_h, 4), Vector3i(sx + 1, stage_h + arch_h, 6), true, tim_g)
		c.box_g(Vector3i(sx - 1, stage_h, 6), Vector3i(sx + 1, stage_h + 2, 7), gold_g, 1)
		c.box_g(Vector3i(sx - 1, stage_h + arch_h - 2, 6), Vector3i(sx + 1, stage_h + arch_h, 7), gold_g, 1)

	# Proscenium gilded header beam & stepped triangular pediment crown
	var top_y := stage_h + arch_h
	c.box_t(Vector3i(-hw - 1, top_y, 3), Vector3i(hw + 1, top_y + 3, 7), false, tim_g)
	c.box_g(Vector3i(-hw, top_y + 1, 7), Vector3i(hw, top_y + 2, 7), gold_g, 1)
	for step in 5:
		c.box_g(Vector3i(-8 + step * 2, top_y + 4 + step, 5), Vector3i(8 - step * 2, top_y + 4 + step, 6), curt_g if step < 3 else gold_g, 1)

	# Draped matte crimson theatrical curtains framing left & right wings (STYLE §3.4 matte!)
	for side: int in [-1, 1]:
		for y in range(stage_h, top_y):
			var pull := 3 + maxi(0, (y - stage_h - 8) / 4)
			for du in range(0, pull):
				var lx := side * (hw - 2 - du)
				c.put_g(lx, y, 4, curt_g if du % 2 == 0 else rug_g, 0)
				c.put_g(lx, y, 5, curt_g, 0)
	# Upper crimson valance swag directly beneath header beam
	c.box_g(Vector3i(-hw + 2, top_y - 3, 5), Vector3i(hw - 2, top_y - 1, 6), curt_g, 0)
	c.box_g(Vector3i(-hw + 2, top_y - 4, 6), Vector3i(hw - 2, top_y - 4, 6), gold_g, 1)

	# Rear (-Z) painted scenic theatre backdrop wall & wing flats (lz = -8..-7, y = stage_h .. top_y - 2)
	for y in range(stage_h, top_y - 1):
		for lx in range(-hw + 1, hw):
			var frame := lx <= -hw + 2 or lx >= hw - 2 or y == top_y - 2
			var sky_band := y >= stage_h + 14
			c.put_g(lx, y, -8, tim_g, 0)
			c.put_g(lx, y, -7, tim_g if frame else (back_g if sky_band else gold_g), 0 if sky_band else 1)

	# Warm shielded brass footlight lanterns along front stage lip (+Z, lz = 7..8)
	for fx: int in [-hw + 5, -7, 7, hw - 5]:
		c.box_g(Vector3i(fx - 1, stage_h, 7), Vector3i(fx + 1, stage_h + 2, 8), iron_g, 0)
		c.put_g(fx, stage_h + 1, 7, lamp_g, 0)

	c.anchors[&"stage"] = c.lp(0, stage_h, 0)
	c.anchors[&"light"] = {pos = c.lp(0, stage_h + 4, 8), kind = &"LAMP"}
	c.use_points.append(c.lp(0, 0, 15))
	return c.result(&"theatre_proscenium_stage")


# ===================================================================== 18. gaming_dice_table

## Baize-topped dark oak hazard & dice gaming table with molded gold-inlaid dice rim,
## ivory dice, gold coin stacks, gambler stools, and asymmetric (+Z) croupier's strongbox & odds slate.
static func gaming_dice_table(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"doak", [&"doak", &"oak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"oak", &"wood"])
	var baize_g := c.grp(&"dpaint", [&"dpaint", &"moss", &"rug"])
	var gold_g := c.grp(&"gold", [&"gold", &"brass", &"cheese"])
	var bone_g := c.grp(&"bone", [&"bone", &"whitewash", &"linen"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"coldlamp"])

	# Grounded heavy turned oak pedestal legs & cross-stretcher (lx = -8..8, lz = -5..5, y = 0..9)
	c.box_t(Vector3i(-6, 0, -3), Vector3i(-4, 9, 3), true, tim_g)
	c.box_t(Vector3i(4, 0, -3), Vector3i(6, 9, 3), true, tim_g)
	c.box_t(Vector3i(-6, 2, -1), Vector3i(6, 3, 1), false, tim_g)

	# Molded dark oak tabletop with raised hazard dice bumper rim & teal baize play surface (y = 10..12)
	for lz in range(-6, 7):
		for lx in range(-9, 10):
			if absi(lx) == 9 and absi(lz) == 6:
				continue
			c.put_g(lx, 10, lz, tim_g, 0)
			var rim := absi(lx) >= 8 or absi(lz) >= 5 or (absi(lx) == 7 and absi(lz) == 5)
			if rim:
				c.put_g(lx, 11, lz, tim_g, 0)
				c.put_g(lx, 12, lz, gold_g if (lx + lz) % 4 == 0 else tim_g, 1)
			else:
				var line := lx == 0 or lz == 0
				c.put_g(lx, 11, lz, gold_g if line else baize_g, 0)

	# Ivory dice cubes, gold coin stacks & brass center candelabra on the felt!
	c.put_g(-3, 12, 2, bone_g, 1)
	c.put_g(-1, 12, 3, bone_g, 1)
	c.box_g(Vector3i(3, 12, -2), Vector3i(4, 13, -1), gold_g, 1)
	c.box_g(Vector3i(-5, 12, -3), Vector3i(-4, 12, -2), gold_g, 0)
	c.box_g(Vector3i(0, 12, 0), Vector3i(0, 15, 0), gold_g, 1)
	c.put_g(0, 16, 0, lamp_g, 0)

	# Grounded wooden gambler stools along north & west sides (lz = -9..-7, lx = -13..-11)
	for sx: int in [-5, 5]:
		c.box_t(Vector3i(sx - 1, 0, -9), Vector3i(sx + 1, 6, -7), true, plk_g)
	c.box_t(Vector3i(-13, 0, -1), Vector3i(-11, 6, 1), true, plk_g)

	# Asymmetric (+Z) iron-banded croupier's strongbox & wager tally easel at south end (lz = 7..10)
	c.box_t(Vector3i(-3, 0, 7), Vector3i(3, 6, 10), false, tim_g)
	c.box_g(Vector3i(-3, 2, 7), Vector3i(3, 2, 10), iron_g, 0)
	c.box_g(Vector3i(-3, 5, 7), Vector3i(3, 5, 10), iron_g, 0)
	c.put_g(0, 4, 10, gold_g, 1)

	c.anchors[&"table"] = c.lp(0, 11, 0)
	c.anchors[&"light"] = {pos = c.lp(0, 17, 0), kind = &"LAMP"}
	c.use_points.append(c.lp(0, 0, 13))
	return c.result(&"gaming_dice_table")
