class_name M8CityOps
extends RefCounted
## The 18 reusable M8 Pack B Port, Craft, Sacred, Fortress & Dark voxel builder operations
## (docs/STRUCTURES.md §11, docs/STYLE_RULES.md, docs/SCALE.md).
##
## Ops:
##   flying_buttress, rose_window, cloister_arcade, standing_trilithon,
##   lighthouse_lantern, timber_crane, loading_hoist, wharf_pier,
##   portcullis_arch, machicolation_parapet, sea_breakwater, palace_colonnade,
##   courtyard_fountain, brew_copper_vat, giant_bellows, armour_stand,
##   apothecary_cabinet, pyre_bier
##
## Conventions:
##   - 1 voxel = 1/16 m (6.25 cm); human scale per docs/SCALE.md (capsule 26 tall, radius 4.5).
##   - `origin` is (x, floor_y, z), where floor_y is the first air voxel above ground/floor.
##   - Every op accepts opts: {facing: Vector3i, materials: Dictionary, seed: int, ...}.
##   - Every op returns {op, origin, facing, bounds: AABB, min_p, max_p, use_points: Array, anchors: Dictionary, voxels: int}.
##   - Every solid voxel placed by every op is 6-connected to its grounded base (zero floating voxels).
##   - Cloth/banners strictly use matte non-swaying, non-glowing groups (STYLE_RULES §3.4).
##   - Deterministic only: zero global RNG calls.

const OP_NAMES: Array[StringName] = [
	&"flying_buttress",
	&"rose_window",
	&"cloister_arcade",
	&"standing_trilithon",
	&"lighthouse_lantern",
	&"timber_crane",
	&"loading_hoist",
	&"wharf_pier",
	&"portcullis_arch",
	&"machicolation_parapet",
	&"sea_breakwater",
	&"palace_colonnade",
	&"courtyard_fountain",
	&"brew_copper_vat",
	&"giant_bellows",
	&"armour_stand",
	&"apothecary_cabinet",
	&"pyre_bier",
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
		&"flying_buttress": return flying_buttress(vol, pal, origin, opts)
		&"rose_window": return rose_window(vol, pal, origin, opts)
		&"cloister_arcade": return cloister_arcade(vol, pal, origin, opts)
		&"standing_trilithon": return standing_trilithon(vol, pal, origin, opts)
		&"lighthouse_lantern": return lighthouse_lantern(vol, pal, origin, opts)
		&"timber_crane": return timber_crane(vol, pal, origin, opts)
		&"loading_hoist": return loading_hoist(vol, pal, origin, opts)
		&"wharf_pier": return wharf_pier(vol, pal, origin, opts)
		&"portcullis_arch": return portcullis_arch(vol, pal, origin, opts)
		&"machicolation_parapet": return machicolation_parapet(vol, pal, origin, opts)
		&"sea_breakwater": return sea_breakwater(vol, pal, origin, opts)
		&"palace_colonnade": return palace_colonnade(vol, pal, origin, opts)
		&"courtyard_fountain": return courtyard_fountain(vol, pal, origin, opts)
		&"brew_copper_vat": return brew_copper_vat(vol, pal, origin, opts)
		&"giant_bellows": return giant_bellows(vol, pal, origin, opts)
		&"armour_stand": return armour_stand(vol, pal, origin, opts)
		&"apothecary_cabinet": return apothecary_cabinet(vol, pal, origin, opts)
		&"pyre_bier": return pyre_bier(vol, pal, origin, opts)
		_:
			push_error("M8CityOps: unknown op %s" % op_name)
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
		seed_val = M8CityOps._safe_int(opts.get("seed", 1), 1)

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


# ===================================================================== 1. flying_buttress

## Gothic masonry flying buttress: stepped outer pier (+Z), twin arched flyer struts reaching back
## toward the nave clerestory (-Z), and a tall crocket pinnacle spirelet atop the outer pier.
static func flying_buttress(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var h: int = clampi(_safe_int(opts.get("height", 56), 56), 36, 92)
	var reach: int = clampi(_safe_int(opts.get("reach", 16), 16), 10, 24)

	# Grounded stepped outer pier at lz = reach - 4 .. reach + 2
	var pz0 := reach - 4
	var pz1 := reach + 2
	c.box_stone(Vector3i(-4, -1, pz0 - 1), Vector3i(4, 10, pz1 + 1), st_g)
	c.box_stone(Vector3i(-3, 11, pz0), Vector3i(3, h, pz1), st_g)
	# Moulded stone drip-course weathering ledges on outer pier (+Z face)
	for wy: int in [11, h / 2, h]:
		c.box_g(Vector3i(-4, wy, pz0 - 1), Vector3i(4, wy + 1, pz1 + 1), st_g, 3)

	# Gothic pinnacle spirelet atop pier (y = h+2 .. h+20, strictly 6-connected tapered pyramid)
	var pc_z := (pz0 + pz1) / 2
	for dy in range(0, 18):
		var rad := 3 if dy < 5 else (2 if dy < 11 else (1 if dy < 15 else 0))
		c.box_stone(Vector3i(-rad, h + 2 + dy, pc_z - rad), Vector3i(rad, h + 2 + dy, pc_z + rad), st_g)
	c.put_g(0, h + 20, pc_z, st_g, 3)

	# Inner respond pilaster at lz = -2 .. 0 (grounds standalone op cleanly and bonds seamlessly into nave wall!)
	c.box_stone(Vector3i(-2, -1, -2), Vector3i(2, h + 6, 0), st_g)

	# Lower & upper arched flying-buttress struts (6-connected parabolic curve from pier to nave clerestory!)
	var tiers := [h - 18, h - 4]
	for ti in tiers.size():
		var y_outer: int = tiers[ti]
		var y_inner: int = y_outer + 9
		var prev_y := y_inner
		for lz in range(0, pz0 + 1):
			var t := float(lz) / float(maxi(1, pz0))
			var arch_y := roundi(lerpf(float(y_inner), float(y_outer), t * t * 0.7 + t * 0.3))
			var y_lo := mini(prev_y, arch_y) - 2
			var y_hi := maxi(prev_y, arch_y) + 2
			c.box_stone(Vector3i(-2, y_lo, lz), Vector3i(2, y_hi, lz), st_g)
			# Coping stone along top ridge of flyer
			c.box_g(Vector3i(-2, y_hi + 1, lz), Vector3i(2, y_hi + 1, lz), st_g, 3)
			prev_y = arch_y

	c.anchors[&"pinnacle"] = c.lp(0, h + 20, pc_z)
	c.use_points.append(c.lp(0, 0, pz1 + 6))
	return c.result(&"flying_buttress")


# ===================================================================== 2. rose_window

## Monumental Gothic circular rose window set inside a stone lancet wall surround with
## radiating lead/iron mullions, polychrome stained-glass petals, and proud +Z sill/hood mould.
static func rose_window(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var lead_g := c.grp(&"lead", [&"lead", &"iron", &"dark"])
	var stn_g := c.grp(&"stained", [&"stained", &"pane", &"lamp"])
	var rad: int = clampi(_safe_int(opts.get("radius", 11), 11), 6, 15)
	var base_y: int = maxi(0, _safe_int(opts.get("base_y", 0), 0))
	var cy := base_y + rad + 4

	# Grounded outer frame surround (lx = -(rad+4)..rad+4, lz = -1..1) so standalone op has 0 floaters!
	var hw := rad + 4
	c.box_stone(Vector3i(-hw, -1, -1), Vector3i(hw, cy + rad + 4, 1), st_g)
	# Projecting front hood-moulding sill & top pediment lip on +Z face (lz = 2 -> clear +Z asymmetry!)
	c.box_g(Vector3i(-hw - 1, base_y + 1, 1), Vector3i(hw + 1, base_y + 3, 2), st_g, 3)
	c.box_g(Vector3i(-hw, cy + rad + 3, 1), Vector3i(hw, cy + rad + 4, 2), st_g, 3)

	# Carve circular recess on outer +Z face (STYLE D2 relief) & populate radial tracery + stained glass
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var dist := sqrt(float(dx * dx + dy * dy))
			if dist > float(rad) + 0.35:
				continue
			var wy := cy + dy
			# Outer circular stone ring bevel at lz = 1, recessed tracery at lz = 0, dark/glow back at lz = -1
			if dist >= float(rad) - 1.3:
				c.put_stone(dx, wy, 1, st_g)
				c.put_stone(dx, wy, 0, st_g)
				c.put_stone(dx, wy, -1, st_g)
			else:
				c.clear(dx, wy, 1)
				var ang := atan2(float(dy), float(dx))
				var spoke := absi(dx) <= 1 or absi(dy) <= 1 or absi(absi(dx) - absi(dy)) <= 1
				var inner_ring := absf(dist - float(rad) * 0.48) <= 0.85 or dist <= 2.2
				if spoke or inner_ring:
					c.put_g(dx, wy, 0, lead_g, 0)
					c.put_g(dx, wy, -1, lead_g, 0)
				else:
					var petal := posmod(int(floor((ang + PI) / (PI / 4.0))) + (1 if dist > float(rad) * 0.5 else 0), 4)
					c.put_g(dx, wy, 0, stn_g, petal)
					c.put_g(dx, wy, -1, stn_g, petal)
	# Central golden rosette boss
	c.put_g(0, cy, 0, c.grp(&"gold", [&"gold", &"brass", &"lamp"]), 1)
	c.anchors[&"center"] = c.lp(0, cy, 0)
	c.anchors[&"lamp"] = c.lp(0, cy, 2)
	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"rose_window")


# ===================================================================== 3. cloister_arcade

## Vaulted stone cloister arcade walk facing +Z garth: dwarf wall, arched column bays (Masonry.voussoir),
## walkable covered ambulatory (headroom >= 36 vox), and sloped pitched roof overhanging the courtyard!
static func cloister_arcade(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var roof_g := c.grp(&"roof", [&"tile", &"slate", &"shingle"])
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var fl_g := c.grp(&"cobble", [&"cobble", &"dflag", &"ashlar"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 24), 24), 12, 48)
	var depth: int = clampi(_safe_int(opts.get("depth", 16), 16), 12, 22)
	var open_center: bool = bool(opts.get("open_center", true))

	# Paved cloister floor (lz = -depth..2, y = -1)
	c.box_g(Vector3i(-half_w, -1, -depth), Vector3i(half_w, -1, 2), fl_g, -1)
	# Solid back cloister wall at lz = -depth..-depth+1 (grounded, supports roof!)
	c.box_stone(Vector3i(-half_w, -1, -depth), Vector3i(half_w, 42, -depth + 1), st_g)

	# Courtyard-facing arcade along lz = 0..1 (+Z faces garth)
	var bay_w := 16
	for lx in range(-half_w, half_w + 1):
		var in_portal := open_center and absi(lx) <= 7
		var u := posmod(lx + half_w, bay_w)
		var is_col := u <= 2 or lx == -half_w or lx == half_w
		if is_col and not in_portal:
			c.box_stone(Vector3i(lx, -1, 0), Vector3i(lx, 36, 1), st_g)
			# Column base plinth & capital flare
			c.box_g(Vector3i(lx, 0, -1), Vector3i(lx, 2, 2), st_g, 3)
			c.box_g(Vector3i(lx, 26, -1), Vector3i(lx, 27, 2), st_g, 3)
		elif not in_portal:
			# Low stone dwarf parapet wall (y = -1..9) + coping sill
			c.box_stone(Vector3i(lx, -1, 0), Vector3i(lx, 8, 1), st_g)
			c.box_g(Vector3i(lx, 9, 0), Vector3i(lx, 9, 2), st_g, 3)
			# Pointed stone arch head (y = 28..38, clear arch opening beneath)
			var du := absi(u - bay_w / 2)
			var arch_bot := 27 + maxi(0, 7 - du)
			for y in range(arch_bot, 39):
				var ang := atan2(float(y - 26), float(u - bay_w / 2))
				var id := Masonry.voussoir(pal, ang, float(y - arch_bot)) if pal.groups.has(&"mortar") else c.stone(c.lp(lx, y, 0), st_g)
				c.put(lx, y, 0, id)
				c.put(lx, y, 1, id)
		else:
			# Wide clear central doorway portal into cloister garth (y = 36..38 lintel!)
			c.box_stone(Vector3i(lx, 36, 0), Vector3i(lx, 38, 1), st_g)

	# Continuous upper arcade frieze + sloped lean-to timber/tile roof sloping down toward +Z garth!
	c.box_stone(Vector3i(-half_w, 37, 0), Vector3i(half_w, 39, 1), st_g)
	for dz in range(0, depth + 4):
		var lz := -depth + dz
		var ry := 44 - (dz * 6) / (depth + 3)
		for lx in range(-half_w - 1, half_w + 2):
			c.put_g(lx, ry, lz, roof_g, posmod(dz, 2))
			c.put_g(lx, ry - 1, lz, tim_g, 1)
			if dz > 0:
				c.put_g(lx, ry, lz - 1, tim_g, 1)

	c.use_points.append(c.lp(0, 0, -depth / 2))
	return c.result(&"cloister_arcade")


# ===================================================================== 4. standing_trilithon

## Megalithic stone trilithon arch: twin tapered rough-hewn standing orthostats, heavy overhanging
## capstone lintel, carved chalk spiral rune on +Z face, moss skirts, and fallen companion stone.
static func standing_trilithon(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"granite", &"ashlar", &"dstone"])
	var moss_g := c.grp(&"moss", [&"moss", &"dmoss", &"grass"])
	var chalk_g := c.grp(&"chalk", [&"chalk", &"whitewash", &"linen"])
	var h: int = clampi(_safe_int(opts.get("height", 36), 36), 24, 52)
	var half_span: int = clampi(_safe_int(opts.get("half_span", 11), 11), 7, 16)
	var fallen: bool = bool(opts.get("fallen", false))

	# Twin upright tapered megalithic pillars (clear central opening >= half_span*2 - 8)
	for sx: int in [-half_span, half_span]:
		var lean := 1 if (sx < 0 and (c.seed_val % 2 == 0)) else 0
		for y in range(-2, h):
			var hw := 4 if y < 8 else (3 if y < h - 6 else 2)
			var hd := 3 if y < h - 8 else 2
			var shift := (y * lean) / 20
			for lz in range(-hd, hd + 1):
				for lx in range(-hw, hw + 1):
					if absi(lx) == hw and absi(lz) == hd and y > 4:
						continue
					var wx := sx + lx + shift
					var n := VoxelVolume.hash3(wx + c.seed_val, y, lz)
					if y < 6 and n > 0.68:
						c.put_g(wx, y, lz, moss_g, -1)
					else:
						c.put_stone(wx, y, lz, st_g)

	# Massive overhanging monolithic lintel stone (y = h .. h + 7)
	for y in range(h, h + 7):
		var ew := half_span + 6 - (1 if y >= h + 5 else 0)
		var ed := 4 - (1 if y >= h + 5 else 0)
		for lz in range(-ed, ed + 1):
			for lx in range(-ew, ew + 1):
				if absi(lx) == ew and absi(lz) == ed:
					continue
				var top_moss := y == h + 6 and VoxelVolume.hash3(lx, y, lz + c.seed_val) > 0.62
				if top_moss:
					c.put_g(lx, y, lz, moss_g, -1)
				else:
					c.put_stone(lx, y, lz, st_g)

	# Carved weathered pale rune glyph on +Z face of left orthostat (clear facing asymmetry!)
	var rx := -half_span
	c.box_g(Vector3i(rx - 1, 14, 3), Vector3i(rx + 1, 22, 3), chalk_g, 0)
	c.put_g(rx, 18, 3, st_g, 0)
	c.box_g(Vector3i(rx - 2, 18, 3), Vector3i(rx + 2, 18, 3), chalk_g, 0)

	# Optional mossy fallen capstone / offering boulder on +Z front-right apron (STYLE D14!)
	if fallen:
		for y in range(-1, 6):
			for lz in range(8, 16):
				for lx in range(half_span - 2, half_span + 10):
					if y == 5 and (lz == 8 or lz == 15):
						continue
					c.put_g(lx, y, lz, moss_g if (y >= 4 and (lx + lz) % 3 == 0) else st_g, -1)

	c.anchors[&"capstone"] = c.lp(0, h + 7, 0)
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"standing_trilithon")


# ===================================================================== 5. lighthouse_lantern

## Corbelled octagonal lighthouse gallery, iron-mullioned glazed lantern room, blazing brass
## beacon reflector core (+Z beam focus), ribbed verdigris cupola dome, and tall lightning finial!
static func lighthouse_lantern(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"granite"])
	var iron_g := c.grp(&"iron", [&"iron", &"lead", &"dstone"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var lamp_g := c.grp(&"lamp", [&"lamp", &"glass", &"pane"])
	var dome_g := c.grp(&"copper", [&"copper", &"dpaint", &"slate"])
	var rad: int = clampi(_safe_int(opts.get("radius", 14), 14), 10, 18)

	# Grounded corbelled stone gallery plinth (y = -1..6, widens from rad-2 to rad+2!)
	for y in range(-1, 7):
		var cr := rad - 2 + mini(4, (y + 1) / 2)
		for lz in range(-cr, cr + 1):
			for lx in range(-cr, cr + 1):
				if lx * lx + lz * lz <= cr * cr + 4:
					c.put_stone(lx, y, lz, st_g)

	# Stone parapet curb + iron watch-gallery perimeter balustrade around deck edge (y = 7..14, 6-connected!)
	var gr := rad + 1
	for lz in range(-gr, gr + 1):
		for lx in range(-gr, gr + 1):
			var d := sqrt(float(lx * lx + lz * lz))
			if d >= float(gr) - 1.65 and d <= float(gr) + 0.45:
				c.box_stone(Vector3i(lx, 7, lz), Vector3i(lx, 9, lz), st_g)
				var is_post := absi(lx) <= 1 or absi(lz) <= 1 or absi(absi(lx) - absi(lz)) <= 1
				if is_post:
					c.box_g(Vector3i(lx, 10, lz), Vector3i(lx, 14, lz), iron_g, 0)
				else:
					c.put_g(lx, 14, lz, iron_g, 0)

	# Octagonal glazed lantern drum (y = 7..30, radius = rad - 4, 6-connected ring!)
	var lr := rad - 4
	for y in range(7, 31):
		for lz in range(-lr, lr + 1):
			for lx in range(-lr, lr + 1):
				var d := sqrt(float(lx * lx + lz * lz))
				if y <= 11:
					if d <= float(lr) + 0.35:
						c.put_g(lx, y, lz, iron_g if d > float(lr) - 1.6 else st_g, 0)
				elif y == 30:
					if d <= float(lr) + 1.25:
						c.put_g(lx, y, lz, iron_g, 0)
				elif d >= float(lr) - 1.6 and d <= float(lr) + 0.45:
					var mullion := absi(lx) <= 1 or absi(lz) <= 1 or absi(absi(lx) - absi(lz)) <= 1 or y == 20
					if mullion:
						c.put_g(lx, y, lz, iron_g, 0)
					else:
						c.put_g(lx, y, lz, lamp_g, 0)

	# Central rotating parabolic brass beacon mirror (open +Z facing sea -> crisp facing asymmetry!) + blazing core
	c.box_g(Vector3i(-3, 12, -3), Vector3i(3, 16, 3), brass_g, 0)
	for y in range(17, 27):
		for lz in range(-4, 4):
			for lx in range(-4, 4):
				if lx * lx + lz * lz <= 16:
					if lz <= -1 and lx * lx + lz * lz >= 6:
						c.put_g(lx, y, lz, brass_g, 1)  # parabolic brass reflector shield on -Z back
					elif lx * lx + lz * lz <= 9:
						c.put_g(lx, y, lz, lamp_g, 0)   # glowing beacon core

	# Ribbed verdigris-copper cupola dome (y = 31..44, solid 6-connected stepped layers!) + iron spire finial
	var dome_h := 13
	for dy in range(0, dome_h + 1):
		var t := float(dy) / float(dome_h)
		var dr := maxi(1, roundi(float(lr + 1) * sqrt(maxf(0.0, 1.0 - t * t))))
		for lz in range(-dr, dr + 1):
			for lx in range(-dr, dr + 1):
				if lx * lx + lz * lz <= dr * dr + 2:
					var rib := absi(lx) <= 1 or absi(lz) <= 1
					c.put_g(lx, 31 + dy, lz, iron_g if rib else dome_g, 1 if not rib else 0)
	# Brass orb + tall lightning rod + +Z wind vane pennant
	c.box_g(Vector3i(-1, 31 + dome_h + 1, -1), Vector3i(1, 31 + dome_h + 3, 1), brass_g, 1)
	c.box_g(Vector3i(0, 31 + dome_h + 4, 0), Vector3i(0, 31 + dome_h + 12, 0), iron_g, 0)
	c.box_g(Vector3i(0, 31 + dome_h + 9, 1), Vector3i(0, 31 + dome_h + 10, 5), brass_g, 1)

	c.anchors[&"light"] = {pos = c.lp(0, 22, lr + 2), kind = &"FIRE"}
	c.anchors[&"apex"] = c.lp(0, 31 + dome_h + 12, 0)
	c.use_points.append(c.lp(0, 0, rad + 6))
	return c.result(&"lighthouse_lantern")


# ===================================================================== 6. timber_crane

## Harbourside jib cargo crane: timber-braced heavy swivel mast on stone base, angled boom arm
## projecting +Z over the quay, windlass wheel, iron pulley, hemp rope, and suspended cargo crate.
static func timber_crane(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"doak", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var st_g := c.grp(&"stone", [&"ashlar", &"cobble", &"stone"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])

	# Grounded stone & timber cross-sill base (y = -1..4)
	c.box_stone(Vector3i(-6, -1, -6), Vector3i(6, 2, 6), st_g)
	c.box_t(Vector3i(-7, 3, -2), Vector3i(7, 4, 2), false, tim_g)
	c.box_t(Vector3i(-2, 3, -7), Vector3i(2, 4, 7), false, tim_g)

	# Stout central vertical crane mast (y = 0..48) with 4 diagonal base knee braces (6-connected!)
	c.box_t(Vector3i(-2, 0, -2), Vector3i(2, 48, 2), true, tim_g)
	c.line6(Vector3i(-6, 4, 0), Vector3i(-2, 16, 0), tim_g, 0, 1)
	c.line6(Vector3i(6, 4, 0), Vector3i(2, 16, 0), tim_g, 0, 1)
	c.line6(Vector3i(0, 4, -6), Vector3i(0, 16, -2), tim_g, 0, 1)
	c.line6(Vector3i(0, 4, 6), Vector3i(0, 16, 2), tim_g, 0, 1)
	# Iron mast collars & rear counterweight windlass box (-Z side)
	for by: int in [16, 32, 46]:
		c.box_g(Vector3i(-3, by, -3), Vector3i(3, by + 1, 3), iron_g, 0)
	c.box_t(Vector3i(-4, 14, -7), Vector3i(4, 22, -3), false, plk_g)
	c.box_g(Vector3i(-5, 17, -6), Vector3i(5, 19, -4), iron_g, 1)  # windlass axle + handles

	# Diagonal projecting jib boom reaching out to (0, 56, 22) + upper iron tie-rod!
	c.line6(Vector3i(0, 28, 2), Vector3i(0, 56, 22), tim_g, 0, 1)
	c.line6(Vector3i(0, 47, 2), Vector3i(0, 56, 20), iron_g, 0, 0)
	# Iron pulley sheave at boom tip (0, 54..57, 22)
	c.box_g(Vector3i(-1, 53, 21), Vector3i(1, 56, 23), iron_g, 1)

	# Vertical hoist rope descending from pulley (y = 53 down to y = 26) + strapped timber cargo crate (y = 18..25)!
	for y in range(25, 54):
		c.put_g(0, y, 22, rope_g, y % 2)
	c.box_g(Vector3i(-1, 25, 21), Vector3i(1, 26, 23), iron_g, 0)  # hoist hook
	for y in range(18, 25):
		for lz in range(19, 26):
			for lx in range(-3, 4):
				var band := lx == -3 or lx == 3 or y == 18 or y == 24
				c.put_g(lx, y, lz, tim_g if band else plk_g, 0 if band else -1)
	c.box_g(Vector3i(-3, 21, 19), Vector3i(3, 21, 25), rope_g, 0)

	c.anchors[&"boom_tip"] = c.lp(0, 56, 22)
	c.anchors[&"crate"] = c.lp(0, 21, 22)
	c.use_points.append(c.lp(0, 0, -10))
	return c.result(&"timber_crane")


# ===================================================================== 7. loading_hoist

## Warehouse/brewery projecting gable hoist beam with braced timber frame, iron pulley wheel,
## and hanging hoist rope + timber gable hood protruding along +Z.
static func loading_hoist(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var roof_g := c.grp(&"roof", [&"slate", &"tile", &"shingle"])
	var iron_g := c.grp(&"iron", [&"iron", &"dstone"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])
	var beam_y: int = clampi(_safe_int(opts.get("beam_y", 36), 36), 24, 96)
	var ground_frame: bool = bool(opts.get("ground_frame", true))

	# Optional grounded timber wall-frame backing (used standalone so 0 floaters; blends inside gable wall!)
	if ground_frame:
		c.box_t(Vector3i(-8, -1, -2), Vector3i(-6, beam_y + 8, 0), true, tim_g)
		c.box_t(Vector3i(6, -1, -2), Vector3i(8, beam_y + 8, 0), true, tim_g)
		c.box_t(Vector3i(-8, beam_y - 2, -2), Vector3i(8, beam_y + 1, 0), false, tim_g)
		c.box_t(Vector3i(-8, beam_y + 6, -2), Vector3i(8, beam_y + 8, 0), false, tim_g)

	# Heavy projecting cathead hoist beam extending +Z to lz = 14
	c.box_t(Vector3i(-2, beam_y - 1, -2), Vector3i(2, beam_y + 1, 14), false, tim_g)
	# Twin 45-degree timber brackets bracing the beam back to the wall frame
	c.line6(Vector3i(-2, beam_y - 8, 0), Vector3i(-2, beam_y - 1, 8), tim_g, 0, 0)
	c.line6(Vector3i(2, beam_y - 8, 0), Vector3i(2, beam_y - 1, 8), tim_g, 0, 0)
	# Protective pitched wooden hoist hood above beam (y = beam_y+2 .. beam_y+9)
	for step in 7:
		var ry := beam_y + 2 + step
		var hw := 8 - step
		for lz in range(-1, 13):
			c.put_g(-hw, ry, lz, roof_g, step % 2)
			c.put_g(hw, ry, lz, roof_g, step % 2)
			if hw > 0:
				c.put_g(-hw + 1, ry, lz, tim_g, 1)
				c.put_g(hw - 1, ry, lz, tim_g, 1)
	c.box_t(Vector3i(0, beam_y + 9, -1), Vector3i(0, beam_y + 9, 13), false, tim_g)

	# Iron pulley wheel & hanging rope (stops >= 14 vox below beam_y; caller ensures beam_y >= 48 above walkable deck!)
	c.box_g(Vector3i(-1, beam_y - 4, 11), Vector3i(1, beam_y - 1, 13), iron_g, 1)
	var rope_len := mini(14, maxi(6, beam_y - 10))
	for dy in range(1, rope_len + 1):
		c.put_g(0, beam_y - 4 - dy, 12, rope_g, dy % 2)
	c.box_g(Vector3i(-1, beam_y - 4 - rope_len, 12), Vector3i(1, beam_y - 3 - rope_len, 12), iron_g, 0)

	c.anchors[&"pulley"] = c.lp(0, beam_y - 2, 12)
	c.use_points.append(c.lp(0, 0, 12))
	return c.result(&"loading_hoist")


# ===================================================================== 8. wharf_pier

## Pile-and-bearer timber wharf pier extending along +Z with heavy oak pilings, cross-bracing,
## plank deck flush at y = -1 (stand y = 0), rope-wrapped mooring bollards, and moored rowboat (+X side)!
static func wharf_pier(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"goak", &"doak", &"oak"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank", &"wood"])
	var rope_g := c.grp(&"rope", [&"rope", &"canvas"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var paint_g := c.grp(&"ribbon", [&"rpaint", &"dpaint", &"paint"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 16), 16), 10, 28)
	var length: int = clampi(_safe_int(opts.get("length", 32), 32), 16, 56)
	var with_boat: bool = bool(opts.get("boat", true))

	# Heavy timber support pilings grounded down to y = -8 every 12 vox along pier
	for lz in range(0, length + 1, 12):
		for lx: int in [-half_w + 1, 0, half_w - 1]:
			c.box_t(Vector3i(lx - 1, -8, lz - 1), Vector3i(lx + 1, -1, lz + 1), true, tim_g)
		# Transverse bearer beam under deck (y = -3..-2)
		c.box_t(Vector3i(-half_w, -3, lz - 1), Vector3i(half_w, -2, lz + 1), false, tim_g)
	# Longitudinal stringers + flush planked deck (y = -1 -> walkable stand y = 0!)
	for lx: int in [-half_w, 0, half_w]:
		c.box_t(Vector3i(lx, -2, 0), Vector3i(lx, -2, length), false, tim_g)
	for lz in range(0, length + 1):
		var seam := posmod(lz, 5) == 0
		for lx in range(-half_w, half_w + 1):
			var edge := absi(lx) == half_w or lz == length
			c.put_g(lx, -1, lz, tim_g if (edge or seam) else plk_g, 0 if edge else -1)

	# Heavy mooring bollards along west & east edges with coiled hemp mooring ropes
	for lz in range(6, length, 14):
		for sx: int in [-half_w + 1, half_w - 1]:
			c.box_t(Vector3i(sx - 1, 0, lz - 1), Vector3i(sx + 1, 7, lz + 1), true, tim_g)
			c.box_g(Vector3i(sx - 1, 7, lz - 1), Vector3i(sx + 1, 8, lz + 1), iron_g, 0)
			c.box_g(Vector3i(sx - 1, 2, lz - 1), Vector3i(sx + 1, 4, lz + 1), rope_g, 0)

	# Moored painted-strake wooden rowboat tied alongside east (+X) edge (grounded on water bed / tied via pier line!)
	if with_boat:
		var bx := half_w + 8
		var bz := length / 2
		# Grounded boat hull (y = -3..2, resting solidly on shallow harbour/water level y = -3..-1)
		for dz in range(-11, 12):
			var taper := 5 - maxi(0, (absi(dz) - 4) * 5 / 8)
			for dx in range(-taper, taper + 1):
				var rim := absi(dx) == taper or absi(dz) == 11
				c.put_g(bx + dx, -3, bz + dz, tim_g, 1)
				c.put_g(bx + dx, -2, bz + dz, tim_g if rim else plk_g, 0 if rim else 1)
				if rim:
					c.put_g(bx + dx, -1, bz + dz, plk_g, 0)
					c.put_g(bx + dx, 0, bz + dz, paint_g, 0)
					c.put_g(bx + dx, 1, bz + dz, tim_g, 0)
		# Thwart benches inside rowboat (grounded solidly to hull floor y = -2 and gunwales!)
		for tz: int in [-4, 4]:
			var bt := 5 - maxi(0, (absi(tz) - 4) * 5 / 8)
			c.box_t(Vector3i(bx - bt, -1, bz + tz), Vector3i(bx + bt, 0, bz + tz + 1), false, plk_g)
		# 6-connected hemp mooring line tying boat prow to east pier bollard!
		c.line6(Vector3i(half_w - 1, 3, bz - 6), Vector3i(bx - 1, 1, bz - 10), rope_g, 0, 0)

	c.anchors[&"pier_head"] = c.lp(0, 0, length - 4)
	c.use_points.append(c.lp(0, 0, length / 2))
	return c.result(&"wharf_pier")


# ===================================================================== 9. portcullis_arch

## Fortified stone gateway arch with Masonry.voussoir ring, thick gate piers, murder-hole parapet,
## proud keystone, and raised iron-shod timber portcullis grille tucked cleanly >= 34 vox high!
static func portcullis_arch(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var iron_g := c.grp(&"iron", [&"iron", &"lead"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var half_open: int = clampi(_safe_int(opts.get("half_open", 10), 10), 7, 15)
	var clear_h: int = clampi(_safe_int(opts.get("clear_h", 36), 36), 34, 46)
	var depth: int = clampi(_safe_int(opts.get("depth", 10), 10), 6, 16)
	var hd := depth / 2
	var outer_w := half_open + 7

	# Thick grounded masonry gate piers flanking clear passage [-half_open..+half_open]
	c.box_stone(Vector3i(-outer_w, -2, -hd), Vector3i(-half_open - 1, clear_h + 12, hd), st_g)
	c.box_stone(Vector3i(half_open + 1, -2, -hd), Vector3i(outer_w, clear_h + 12, hd), st_g)
	# Overhead bridge deck & spandrel wall above passage (y = clear_h .. clear_h + 12)
	c.box_stone(Vector3i(-outer_w, clear_h, -hd), Vector3i(outer_w, clear_h + 12, hd), st_g)

	# Clear full rectangular walkable passage (width >= 15, height >= 36 -> D1/H1 guaranteed!)
	for y in range(0, clear_h):
		for lz in range(-hd - 1, hd + 2):
			for lx in range(-half_open, half_open + 1):
				c.clear(lx, y, lz)

	# Proud Masonry.voussoir arch ring & projecting central keystone on +Z outer face (strictly backed by solid stone!)
	var arch_cy := clear_h
	for y in range(arch_cy, clear_h + 9):
		for lx in range(-half_open - 3, half_open + 4):
			var d := sqrt(float(lx * lx) / float(maxi(1, (half_open + 2) * (half_open + 2))) + float((y - arch_cy) * (y - arch_cy)) / 64.0)
			if d >= 0.78 and d <= 1.22:
				var ang := atan2(float(y - arch_cy), float(lx))
				var vid := Masonry.voussoir(pal, ang, d * 4.0) if pal.groups.has(&"mortar") else c.stone(c.lp(lx, y, hd + 1), st_g)
				c.put(lx, y, hd + 1, vid)
	# Proud jamb pilasters flanking arch on +Z face
	c.box_stone(Vector3i(-half_open - 3, -1, hd + 1), Vector3i(-half_open - 1, clear_h + 2, hd + 1), st_g)
	c.box_stone(Vector3i(half_open + 1, -1, hd + 1), Vector3i(half_open + 3, clear_h + 2, hd + 1), st_g)
	# Projecting keystone + machicolation corbel lip above arch on +Z face
	c.box_g(Vector3i(-2, clear_h + 4, hd + 1), Vector3i(2, clear_h + 8, hd + 2), st_g, 3)
	for lx in range(-outer_w, outer_w + 1, 5):
		c.box_stone(Vector3i(lx, clear_h + 10, hd + 1), Vector3i(lx + 1, clear_h + 12, hd + 2), st_g)
	c.box_g(Vector3i(-outer_w, clear_h + 13, -hd), Vector3i(outer_w, clear_h + 13, hd + 2), st_g, 3)

	# Raised iron-shod portcullis lattice tucked cleanly at y = clear_h - 2 .. clear_h + 3 (headroom >= 34!)
	for lx in range(-half_open + 1, half_open, 3):
		c.box_t(Vector3i(lx, clear_h - 1, hd - 2), Vector3i(lx, clear_h + 2, hd - 2), true, tim_g)
		c.put_g(lx, clear_h - 2, hd - 2, iron_g, 1)  # sharpened iron spike teeth!
	c.box_g(Vector3i(-half_open, clear_h, hd - 2), Vector3i(half_open, clear_h, hd - 2), iron_g, 0)

	c.anchors[&"passage"] = c.lp(0, 0, 0)
	c.anchors[&"deck_top"] = c.lp(0, clear_h + 14, 0)
	c.use_points.append(c.lp(0, 0, hd + 6))
	return c.result(&"portcullis_arch")


# ===================================================================== 10. machicolation_parapet

## Fortified stone parapet wall with projecting machicolation corbels overhanging +Z,
## alternating merlons with arrow slits, embrasures, and weathered stone coping caps.
static func machicolation_parapet(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"granite", &"dstone"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 20), 20), 8, 56)
	var base_h: int = clampi(_safe_int(opts.get("height", 18), 18), 8, 44)
	var merlon_h: int = clampi(_safe_int(opts.get("merlon_h", 10), 10), 6, 16)

	# Grounded lower curtain wall shaft (lz = -2..1)
	c.box_stone(Vector3i(-half_w, -1, -2), Vector3i(half_w, base_h, 1), st_g)
	# Projecting stepped stone machicolation corbels every 6 vox on +Z face (lz = 2..4)
	for lx in range(-half_w, half_w + 1):
		var u := posmod(lx + half_w, 6)
		if u <= 2:
			c.box_stone(Vector3i(lx, base_h - 5, 2), Vector3i(lx, base_h, 2), st_g)
			c.box_stone(Vector3i(lx, base_h - 3, 3), Vector3i(lx, base_h, 3), st_g)
			c.box_stone(Vector3i(lx, base_h - 1, 4), Vector3i(lx, base_h, 4), st_g)
	# Continuous cantilevered machicolated parapet breastwork (y = base_h+1 .. base_h+5, lz = 1..4)
	c.box_stone(Vector3i(-half_w, base_h + 1, 1), Vector3i(half_w, base_h + 5, 4), st_g)
	# Connect inner top edge continuously to wall shaft so zero gaps exist
	c.box_stone(Vector3i(-half_w, base_h + 1, -2), Vector3i(half_w, base_h + 1, 1), st_g)

	# Alternating crenellated merlons & embrasures along cantilevered front (lz = 2..4)
	for lx in range(-half_w, half_w + 1):
		var m := posmod(lx + half_w, 12)
		if m < 7:
			c.box_stone(Vector3i(lx, base_h + 6, 2), Vector3i(lx, base_h + 5 + merlon_h, 4), st_g)
			c.box_g(Vector3i(lx, base_h + 6 + merlon_h, 2), Vector3i(lx, base_h + 6 + merlon_h, 5), st_g, 3)
			# Cruciform arrow slit in center of merlon
			if m == 3:
				for y in range(base_h + 7, base_h + 4 + merlon_h):
					c.clear(lx, y, 4)
					c.clear(lx, y, 3)
		else:
			c.box_g(Vector3i(lx, base_h + 6, 2), Vector3i(lx, base_h + 6, 5), st_g, 3)

	c.use_points.append(c.lp(0, 0, -6))
	return c.result(&"machicolation_parapet")


# ===================================================================== 11. sea_breakwater

## Battered harbour sea-wall breakwater with sloped seaward armour-stone glacis (+Z),
## iron-grated tidal sluice arch, and flat cobbled harbour wall-walk crest (-Z).
static func sea_breakwater(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"granite", &"ashlar", &"dstone"])
	var cob_g := c.grp(&"cobble", [&"cobble", &"dflag", &"ashlar"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var tim_g := c.grp(&"timber", [&"goak", &"doak", &"oak"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 24), 24), 12, 56)
	var wall_h: int = clampi(_safe_int(opts.get("height", 16), 16), 10, 24)
	var with_sluice: bool = bool(opts.get("sluice", true))

	# Leeward cobbled seawall promenade deck (lz = -12..0, solid top y = wall_h - 1 -> stand y = wall_h)
	c.box_stone(Vector3i(-half_w, -4, -12), Vector3i(half_w, wall_h - 2, 0), st_g)
	c.box_g(Vector3i(-half_w, wall_h - 1, -12), Vector3i(half_w, wall_h - 1, 0), cob_g, -1)

	# Wave-deflecting storm breastwork parapet along seaward rim (lz = 1..4, y = wall_h .. wall_h + 9)
	c.box_stone(Vector3i(-half_w, -4, 1), Vector3i(half_w, wall_h + 8, 4), st_g)
	c.box_g(Vector3i(-half_w, wall_h + 9, 1), Vector3i(half_w, wall_h + 9, 5), st_g, 3)

	# Battered sloped seaward armour-stone talus stepping down along +Z (lz = 5..16)
	for dz in range(0, 12):
		var lz := 5 + dz
		var th := maxi(1, wall_h + 4 - (dz * (wall_h + 3)) / 11)
		for lx in range(-half_w, half_w + 1):
			var jag := int(VoxelVolume.hash3(lx / 3, dz, c.seed_val) * 2.5)
			c.box_stone(Vector3i(lx, -4, lz), Vector3i(lx, th + (jag if dz > 4 else 0), lz), st_g)
	# Heavy timber wave-breaker groyne pilings driven into seaward foot
	for lx in range(-half_w + 6, half_w - 4, 16):
		c.box_t(Vector3i(lx - 1, -4, 14), Vector3i(lx + 1, 10, 16), true, tim_g)

	# Iron-grated tidal sluice arch culvert piercing base of breakwater at lx = -5..5
	if with_sluice:
		for lz in range(-12, 16):
			for lx in range(-4, 5):
				for y in range(0, 8):
					if y == 7 and absi(lx) == 4:
						continue
					c.clear(lx, y, lz)
				c.put_g(lx, -1, lz, wat_g, -1)
				c.put_g(lx, -2, lz, st_g, 0)
		for lx in range(-4, 5, 2):
			c.box_g(Vector3i(lx, 0, 5), Vector3i(lx, 7, 5), iron_g, 0)
		c.box_g(Vector3i(-4, 4, 5), Vector3i(4, 4, 5), iron_g, 0)

	c.anchors[&"crest"] = c.lp(0, wall_h, -6)
	c.use_points.append(c.lp(0, wall_h, -6))
	return c.result(&"sea_breakwater")


# ===================================================================== 12. palace_colonnade

## Classical royal masonry colonnade portico facing +Z: stepped stylobate plinth, fluted
## columns with moulded bases & capitals, proud architrave entablature, and dentil cornice!
static func palace_colonnade(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"granite"])
	var trim_g := c.grp(&"gold", [&"gold", &"brass", &"ochre"])
	var half_w: int = clampi(_safe_int(opts.get("half_w", 28), 28), 12, 48)
	var col_h: int = clampi(_safe_int(opts.get("col_h", 38), 38), 34, 52)
	var spacing: int = clampi(_safe_int(opts.get("spacing", 14), 14), 10, 20)

	# Grounded stepped stylobate base at y = -1..0
	c.box_stone(Vector3i(-half_w - 2, -2, -3), Vector3i(half_w + 2, -1, 4), st_g)

	# Evenly spaced classical columns leaving wide central entrance (>= 16 vox clear!)
	var cols: Array[int] = []
	var x := -half_w
	while x <= half_w:
		if absi(x) >= 9 or half_w < 16:
			cols.append(x)
		x += spacing
	if not cols.has(half_w):
		cols.append(half_w)

	for cx: int in cols:
		# Square moulded plinth base (y = 0..2)
		c.box_g(Vector3i(cx - 2, 0, -2), Vector3i(cx + 2, 2, 2), st_g, 3)
		# Chamfered cylindrical-feel column shaft (y = 3..col_h-4)
		for y in range(3, col_h - 3):
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					if absi(dx) == 2 and absi(dz) == 2:
						continue
					c.put_g(cx + dx, y, dz, st_g, 1 if (dx + dz) % 2 == 0 else 2)
		# Carved capital abacus + gold necking fillet (y = col_h-3..col_h)
		c.box_g(Vector3i(cx - 2, col_h - 3, -2), Vector3i(cx + 2, col_h - 3, 2), trim_g, 0)
		c.box_g(Vector3i(cx - 3, col_h - 2, -3), Vector3i(cx + 3, col_h, 3), st_g, 3)

	# Continuous entablature architrave, frieze & projecting +Z dentil cornice (y = col_h+1..col_h+8)
	c.box_stone(Vector3i(-half_w - 3, col_h + 1, -3), Vector3i(half_w + 3, col_h + 5, 3), st_g)
	for lx in range(-half_w - 2, half_w + 3, 4):
		c.box_g(Vector3i(lx, col_h + 5, 4), Vector3i(lx + 1, col_h + 6, 4), st_g, 3)
	c.box_g(Vector3i(-half_w - 4, col_h + 7, -3), Vector3i(half_w + 4, col_h + 8, 5), st_g, 3)

	c.anchors[&"cornice_top"] = c.lp(0, col_h + 9, 0)
	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"palace_colonnade")


# ===================================================================== 13. courtyard_fountain

## Tiered octagonal palace/cloister stone fountain basin filled with shimmering dwater,
## carved central spire pedestal, spouting water jets, and front +Z step accent.
static func courtyard_fountain(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"stone", [&"ashlar", &"whitewash", &"granite"])
	var wat_g := c.grp(&"water", [&"dwater"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var rad: int = clampi(_safe_int(opts.get("radius", 10), 10), 7, 14)

	# Grounded octagonal outer stone basin rim & water pool (y = -1..6)
	for y in range(-1, 7):
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				var oct := maxi(absi(lx), absi(lz)) <= rad and (absi(lx) + absi(lz) <= rad + rad / 2)
				if not oct:
					continue
				var edge := maxi(absi(lx), absi(lz)) >= rad - 1 or (absi(lx) + absi(lz) >= rad + rad / 2 - 1)
				if y <= 0:
					c.put_stone(lx, y, lz, st_g)
				elif edge:
					c.put_g(lx, y, lz, st_g, 3 if y == 6 else -1)
				elif y <= 4:
					c.put_g(lx, y, lz, wat_g, 1 if y == 4 else 0)
	# Front +Z carved kneeling step & bronze lion spout medallion (asymmetry!)
	c.box_g(Vector3i(-4, -1, rad + 1), Vector3i(4, 1, rad + 3), st_g, 3)
	c.box_g(Vector3i(-1, 3, rad), Vector3i(1, 5, rad + 1), brass_g, 1)

	# Central tiered fountain pedestal & upper catch-bowl (y = 1..20)
	c.box_stone(Vector3i(-3, 1, -3), Vector3i(3, 10, 3), st_g)
	for lz in range(-5, 6):
		for lx in range(-5, 6):
			if lx * lx + lz * lz <= 25:
				var rim := lx * lx + lz * lz >= 16
				c.put_g(lx, 11, lz, st_g, 3)
				c.put_g(lx, 12, lz, st_g if rim else wat_g, 3 if rim else 1)
	c.box_stone(Vector3i(-2, 12, -2), Vector3i(2, 18, 2), st_g)
	c.box_g(Vector3i(-1, 19, -1), Vector3i(1, 20, 1), brass_g, 1)
	# 4 falling 6-connected water streams spilling from upper bowl down into lower basin!
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		c.line6(Vector3i(d.x * 2, 18, d.y * 2), Vector3i(d.x * 5, 13, d.y * 5), wat_g, 1, 0)
		for y in range(5, 13):
			c.put_g(d.x * 5, y, d.y * 5, wat_g, 1)

	c.anchors[&"basin_center"] = c.lp(0, 12, 0)
	c.use_points.append(c.lp(0, 0, rad + 6))
	return c.result(&"courtyard_fountain")


# ===================================================================== 14. brew_copper_vat

## Brewhouse brick firebox + bulbous riveted copper boiling kettle + curved swan-neck copper
## condenser pipe descending into a hooped oak cooling barrel!
static func brew_copper_vat(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var brk_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"stone"])
	var cop_g := c.grp(&"copper", [&"copper", &"pot", &"brass"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var emb_g := c.grp(&"ember", [&"hot", &"ember", &"lamp"])
	var tim_g := c.grp(&"timber", [&"oak", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])

	# Grounded brick furnace drum (lx = -6..6, lz = -6..6, y = -1..9) with glowing +Z stoking mouth
	for y in range(-1, 10):
		for lz in range(-6, 7):
			for lx in range(-6, 7):
				if lx * lx + lz * lz <= 40:
					c.put_stone(lx, y, lz, brk_g)
	# Stoking firebox mouth on +Z front
	for y in range(1, 6):
		for lx in range(-2, 3):
			c.clear(lx, y, 5)
			c.clear(lx, y, 6)
			c.put_g(lx, y, 4, emb_g, 0 if y <= 3 else 1)
	c.box_g(Vector3i(-3, 6, 5), Vector3i(3, 6, 6), iron_g, 0)

	# Bulbous copper mash/boiling kettle dome (y = 10..26)
	for y in range(10, 27):
		var rad := 7 if y < 18 else (6 if y < 22 else (4 if y < 25 else 2))
		for lz in range(-rad, rad + 1):
			for lx in range(-rad, rad + 1):
				if lx * lx + lz * lz <= rad * rad + 2:
					var band := y == 14 or y == 20
					c.put_g(lx, y, lz, iron_g if band else cop_g, 0)

	# Arched copper swan-neck condenser tube reaching +X to oak cooling cask (lx = 12, lz = 0)!
	c.line6(Vector3i(0, 27, 0), Vector3i(6, 30, 0), cop_g, 0, 0)
	c.line6(Vector3i(6, 30, 0), Vector3i(12, 26, 0), cop_g, 0, 0)
	c.line6(Vector3i(12, 26, 0), Vector3i(12, 12, 0), cop_g, 0, 0)

	# Grounded hooped oak cooling worm vat at lx = 9..15, lz = -3..3, y = -1..12
	for y in range(-1, 13):
		for lz in range(-3, 4):
			for lx in range(9, 16):
				if (lx - 12) * (lx - 12) + lz * lz <= 11:
					var hoop := y == 3 or y == 9
					c.put_g(lx, y, lz, iron_g if hoop else (tim_g if y == 12 else plk_g), 0)
	# Brass spigot on +Z front of cooling barrel
	c.put_g(12, 3, 4, c.grp(&"brass", [&"brass", &"gold"]), 1)

	c.anchors[&"light"] = {pos = c.lp(0, 4, 7), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 10))
	return c.result(&"brew_copper_vat")


# ===================================================================== 15. giant_bellows

## Industrial forge bellows: heavy timber A-frame trestle, giant pleated dark-leather bellows bag
## tapering toward +Z iron tuyere nozzle feeding into a roaring stone smelting blast hearth!
static func giant_bellows(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"dtimber"])
	var plk_g := c.grp(&"plank", [&"dplank", &"plank"])
	var leath_g := c.grp(&"rag", [&"rag", &"char", &"dark"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var st_g := c.grp(&"hearth_stone", [&"brick", &"ashlar", &"dstone"])
	var emb_g := c.grp(&"ember", [&"hot", &"ember", &"lamp"])

	# Heavy timber A-frame trestles supporting bellows along lz = -10..4
	for pz: int in [-10, -2]:
		c.box_t(Vector3i(-6, -1, pz), Vector3i(-4, 14, pz + 1), true, tim_g)
		c.box_t(Vector3i(4, -1, pz), Vector3i(6, 14, pz + 1), true, tim_g)
		c.box_t(Vector3i(-6, 7, pz), Vector3i(6, 8, pz + 1), false, tim_g)
	# Overhead rocker cam beam rising to y = 24
	c.box_t(Vector3i(-7, -1, -6), Vector3i(-5, 24, -4), true, tim_g)
	c.box_t(Vector3i(5, -1, -6), Vector3i(7, 24, -4), true, tim_g)
	c.box_t(Vector3i(-7, 22, -6), Vector3i(7, 24, -4), false, tim_g)
	# Vertical iron push-rod connecting rocker beam to bellows upper board
	c.box_g(Vector3i(0, 17, -6), Vector3i(0, 22, -5), iron_g, 0)

	# Giant tapered pleated bellows body (lz = -12..6, narrows toward +Z nozzle!)
	for lz in range(-12, 7):
		var t := float(lz + 12) / 18.0  # 0 at rear wide end -> 1 at front nozzle
		var hw := maxi(1, roundi(lerpf(6.0, 1.0, t)))
		var hh := maxi(2, roundi(lerpf(9.0, 2.0, t)))
		for lx in range(-hw, hw + 1):
			c.put_g(lx, 9, lz, plk_g, 1)            # lower paddle board
			c.put_g(lx, 9 + hh, lz, plk_g, 0)       # upper hinged paddle board
			for y in range(10, 9 + hh):
				var pleat := posmod(y, 2) == 0
				c.put_g(lx, y, lz, leath_g if pleat else tim_g, 0 if pleat else 1)
	# Iron tuyere blast pipe extending into smelting furnace (+Z, lz = 7..10)
	c.box_g(Vector3i(-1, 9, 7), Vector3i(1, 11, 10), iron_g, 1)

	# Grounded stone blast smelting furnace at +Z end (lx = -6..6, lz = 10..18, y = -1..26)
	c.box_stone(Vector3i(-6, -1, 10), Vector3i(6, 22, 18), st_g)
	c.box_stone(Vector3i(-4, 23, 12), Vector3i(4, 28, 16), st_g)
	# Glowing crucible mouth facing -X & +Z
	for y in range(6, 14):
		for lx in range(-3, 4):
			c.clear(lx, y, 17)
			c.clear(lx, y, 18)
			c.put_g(lx, y, 15, emb_g, 0 if y < 11 else 1)
			c.put_g(lx, y, 16, emb_g, 1)

	c.anchors[&"light"] = {pos = c.lp(0, 10, 19), kind = &"FIRE"}
	c.use_points.append(c.lp(-10, 0, 0))
	return c.result(&"giant_bellows")


# ===================================================================== 16. armour_stand

## Articulated steel-plate suit of armour on a heavy oak plinth + heraldic waist tabard +
## flanking wooden quenching trough filled with water/oil!
static func armour_stand(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])
	var iron_g := c.grp(&"iron", [&"iron", &"slate"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var rib_g := c.grp(&"ribbon", [&"rpaint", &"rug", &"dpaint"])
	var wat_g := c.grp(&"water", [&"dwater"])

	# Grounded oak stand pedestal & central timber cross-post (y = -1..24)
	c.box_t(Vector3i(-4, -1, -3), Vector3i(4, 2, 3), false, tim_g)
	c.box_t(Vector3i(-1, 2, -1), Vector3i(1, 24, 1), true, tim_g)
	c.box_t(Vector3i(-5, 18, -1), Vector3i(5, 19, 1), false, tim_g)  # shoulder arm bar

	# Steel greaves & heraldic tabard skirt (y = 3..11)
	for sx: int in [-2, 2]:
		c.box_g(Vector3i(sx - 1, 3, -1), Vector3i(sx, 11, 1), iron_g, 1)
	c.box_g(Vector3i(-2, 7, 1), Vector3i(2, 12, 2), rib_g, 0)
	c.box_g(Vector3i(-3, 12, -2), Vector3i(3, 12, 2), brass_g, 1)  # waist belt

	# Curved steel cuirass breastplate & pauldrons (y = 13..20)
	c.box_g(Vector3i(-3, 13, -2), Vector3i(3, 20, 2), iron_g, 1)
	c.box_g(Vector3i(-2, 15, 2), Vector3i(2, 18, 2), iron_g, 1)
	c.put_g(0, 17, 2, brass_g, 1)  # chest emblem boss
	for sx: int in [-5, 4]:
		c.box_g(Vector3i(sx, 16, -2), Vector3i(sx + 1, 20, 2), iron_g, 0)  # pauldrons

	# Visored sallet/great helm facing +Z (y = 21..26) with dark visor slit + crest plume!
	c.box_g(Vector3i(-2, 21, -2), Vector3i(2, 25, 2), iron_g, 1)
	c.box_g(Vector3i(-1, 23, 2), Vector3i(1, 23, 2), c.grp(&"dark", [&"dark"]), 0)
	c.box_g(Vector3i(0, 26, -2), Vector3i(0, 28, 1), rib_g, 0)

	# Adjacent timber-and-iron quench trough at +X (lx = 6..13, lz = -3..3, y = -1..7)
	c.box_t(Vector3i(6, -1, -3), Vector3i(13, 6, 3), false, plk_g)
	c.box_g(Vector3i(7, 5, -2), Vector3i(12, 6, 2), wat_g, 1)
	c.box_g(Vector3i(6, 2, -3), Vector3i(13, 2, 3), iron_g, 0)

	c.use_points.append(c.lp(0, 0, 7))
	return c.result(&"armour_stand")


# ===================================================================== 17. apothecary_cabinet

## Tall oak apothecary shelving wall packed with coloured potion vials, dried herb bundles,
## brass balance scales, mortar & pestle, and front counter drawer bank (+Z)!
static func apothecary_cabinet(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var tim_g := c.grp(&"timber", [&"oak", &"dtimber", &"wood"])
	var plk_g := c.grp(&"plank", [&"plank", &"dplank"])
	var pot_g := c.grp(&"potion", [&"potion", &"stained", &"rpaint"])
	var herb_g := c.grp(&"herb", [&"herb", &"leaf", &"moss"])
	var brass_g := c.grp(&"brass", [&"brass", &"gold"])
	var glow_g := c.grp(&"glow", [&"fungus", &"lamp", &"pane"])

	# Grounded lower apothecary drawer counter (lx = -11..11, lz = -3..3, y = -1..11)
	c.box_t(Vector3i(-11, -1, -3), Vector3i(11, 10, 2), false, tim_g)
	c.box_t(Vector3i(-11, 11, -3), Vector3i(11, 11, 3), false, plk_g)
	# Little wooden drawer knobs on +Z front face
	for dx in range(-9, 10, 4):
		c.put_g(dx, 4, 3, brass_g, 1)
		c.put_g(dx, 8, 3, brass_g, 1)

	# Upper recessed shelving backboard & sides (lz = -3..0, y = 12..31)
	c.box_t(Vector3i(-11, 12, -3), Vector3i(11, 31, -3), false, plk_g)
	c.box_t(Vector3i(-11, 12, -3), Vector3i(-10, 31, 0), true, tim_g)
	c.box_t(Vector3i(10, 12, -3), Vector3i(11, 31, 0), true, tim_g)
	c.box_t(Vector3i(-12, 31, -3), Vector3i(12, 32, 1), false, tim_g)  # proud cornice crown

	# 3 packed apothecary shelves at y = 17, 23, 29 with vials, herbs & jars!
	for sy: int in [17, 23, 29]:
		c.box_t(Vector3i(-10, sy, -2), Vector3i(10, sy, 0), false, plk_g)
		if sy < 29:
			for lx in range(-8, 9, 3):
				var pick_n := posmod(lx + sy + c.seed_val, 4)
				var ig: StringName = pot_g if pick_n == 0 else (herb_g if pick_n == 1 else (glow_g if pick_n == 2 else &"clay"))
				var ih := 3 if pick_n != 1 else 2
				c.box_g(Vector3i(lx, sy + 1, -1), Vector3i(lx + 1, sy + ih, -1), ig, posmod(lx, 2))
				if ih == 3:
					c.put_g(lx, sy + 4, -1, &"linen", 0)  # cork stopper

	# Countertop brass apothecary balance scales (left) + stone mortar & pestle (right)
	c.box_g(Vector3i(-6, 12, 0), Vector3i(-6, 16, 0), brass_g, 0)
	c.box_g(Vector3i(-8, 15, 0), Vector3i(-4, 15, 0), brass_g, 1)
	c.put_g(-8, 14, 0, brass_g, 1)
	c.put_g(-4, 14, 0, brass_g, 1)
	c.box_g(Vector3i(5, 12, 0), Vector3i(7, 13, 2), c.grp(&"stone", [&"ashlar", &"whitewash"]), 2)
	c.put_g(6, 14, 1, herb_g, 0)

	c.use_points.append(c.lp(0, 0, 8))
	return c.result(&"apothecary_cabinet")


# ===================================================================== 18. pyre_bier

## Somber stepped stone cremation platform with 4 corner iron fire-bowls, stacked cross-cribbed
## oak funeral pyre timber, ash-ring perimeter, glowing ember core, and front +Z ritual steps!
static func pyre_bier(vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary:
	var c := _Ctx.new(vol, pal, origin, opts)
	var st_g := c.grp(&"cstone", [&"cstone", &"dstone", &"ashlar"])
	var ash_g := c.grp(&"ash", [&"ash", &"stone"])
	var char_g := c.grp(&"char", [&"char", &"doak", &"dark"])
	var tim_g := c.grp(&"timber", [&"doak", &"oak", &"wood"])
	var iron_g := c.grp(&"iron", [&"iron"])
	var emb_g := c.grp(&"ember", [&"hot", &"ember", &"lamp"])

	# Grounded stepped stone funeral dais (lx = -16..16, lz = -12..12, y = -1..6) + +Z approach steps
	c.box_stone(Vector3i(-16, -2, -12), Vector3i(16, 2, 12), st_g)
	c.box_stone(Vector3i(-13, 3, -9), Vector3i(13, 5, 9), st_g)
	c.box_stone(Vector3i(-7, -1, 13), Vector3i(7, 2, 16), st_g)  # +Z steps (asymmetry!)

	# Grey ash bed covering inner hearth top (y = 6)
	c.box_g(Vector3i(-11, 6, -7), Vector3i(11, 6, 7), ash_g, -1)

	# Cross-stacked funeral pyre timber cribwork (y = 7..14) with charred glowing core
	for layer in 4:
		var y0 := 7 + layer * 2
		var along_x := layer % 2 == 0
		if along_x:
			for lz in range(-5, 6, 2):
				c.box_t(Vector3i(-9, y0, lz), Vector3i(9, y0 + 1, lz), false, char_g if layer == 0 else tim_g)
		else:
			for lx in range(-8, 9, 3):
				c.box_t(Vector3i(lx, y0, -6), Vector3i(lx + 1, y0 + 1, 6), false, char_g if layer == 1 else tim_g)
	# Glowing ember heart tucked into lower cribwork vents
	for lx in range(-6, 7, 3):
		c.put_g(lx, 7, 0, emb_g, 0)
		c.put_g(lx, 8, 5, emb_g, 1)

	# Four corner wrought-iron corner fire-braziers on stone plinth posts (grounded at y = 6..15)
	for sx: int in [-14, 14]:
		for sz: int in [-10, 10]:
			c.box_stone(Vector3i(sx - 1, 3, sz - 1), Vector3i(sx + 1, 10, sz + 1), st_g)
			c.box_g(Vector3i(sx - 2, 11, sz - 2), Vector3i(sx + 2, 13, sz + 2), iron_g, 0)
			c.box_g(Vector3i(sx - 1, 12, sz - 1), Vector3i(sx + 1, 14, sz + 1), emb_g, 0)

	c.anchors[&"bier_top"] = c.lp(0, 15, 0)
	c.anchors[&"light"] = {pos = c.lp(0, 18, 0), kind = &"FIRE"}
	c.use_points.append(c.lp(0, 0, 20))
	return c.result(&"pyre_bier")
