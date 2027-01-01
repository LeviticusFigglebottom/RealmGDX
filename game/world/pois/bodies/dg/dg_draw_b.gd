extends RefCounted
## What the wrecks, drowned and hidden places are drawn with (docs/cloud/dg/BODIES_B.md): strokes over PoiCanvas in
## metres, and a Frame - a set square that can lie askew - so that a hull heels, a roof sags and a wagon sinks by its
## wheels without a hole in it. Every stroke in a Frame is an oriented box filled row by row; what is thinner than a
## voxel is made just thick enough to stay whole (joined by faces), so nothing floats however it leans.
## All chance is the canvas's own (c.r01, c.h): the same spec gives the same voxels on any thread.

const S := PoiCanvas.S
const INV := PoiCanvas.INV
const METAL := "iron"          # theme-lint: ok (a palette role of PoiStyle)
const GILT := "gold"           # theme-lint: ok (a palette role of PoiStyle, no coin)

static var _sym: PoiSymbols = null
static var _lock := Mutex.new()


static func put(c: PoiCanvas, name: String, x: float, z: float, rot := 0, p := {}) -> void:
	_lock.lock()
	if not is_instance_valid(_sym):
		_sym = PoiSymbols.new()
	var s := _sym
	_lock.unlock()
	s.draw(name, c, x, z, rot, p)


## The seed well stirred, first thing a body does: neighbouring seeds draw nearly the same numbers from the canvas.
static func stir(c: PoiCanvas, spec: Dictionary) -> void:
	c.seed_v = seed_of(spec)


static func seed_of(spec: Dictionary) -> int:
	var x := int(spec["seed"]) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	return ((x ^ (x >> 16)) & 0xFFFFF) + 7


## Somebody is here now.
static func alive(c: PoiCanvas) -> bool:
	return c.state == "occupied"


## How far gone the place is, 0 (whole) to 1: its state, and a little of its own wear.
static func wear(c: PoiCanvas, spec: Dictionary) -> float:
	var base: float = {"occupied": 0.3, "intact": 0.2, "abandoned": 0.55, "cleared": 0.45, "ruined": 0.85}.get(c.state, 0.5)
	return clampf(base + (float(spec.get("wear", 0.5)) - 0.5) * 0.24, 0.05, 1.0)


## What was done here and is seen: robbed (searched, raided, looted), cleared (raided: they are gone), tended, laid, burnt
## (its cause), or any choice of its card by its id (read, view, scout, pay).
static func used(spec: Dictionary, what: String) -> bool:
	match what:
		"robbed":
			return PoiBody.marked(spec, "looted") or PoiBody.did(spec, "search") or PoiBody.did(spec, "raid")
		"cleared":
			return PoiBody.marked(spec, "cleared") or PoiBody.did(spec, "raid")
		"tended", "laid":
			return PoiBody.marked(spec, what)
		"burnt":
			var cause := String(spec.get("cause", ""))
			return cause.contains("fire") or cause.contains("burn")
	return PoiBody.did(spec, what)


## A role of this body's own, from the first named group the land or the shared palette knows. `land`: another land's colours,
## for a thing that is the same everywhere (ice).
static func role(c: PoiCanvas, name: String, groups: Array, glow := false, land := "") -> void:
	if c.roles.has(name):
		return
	var bj := PoiStyle.biome_json(String(c.style.get("biome", "")) if land == "" else land)
	for g: String in groups:
		var gn := StringName(g)
		if not c.pal.groups.has(gn):
			var hx := PoiStyle.group_hexes(g, bj)
			if hx.is_empty():
				continue
			c.pal.register_group(gn, hx.slice(0, 3), 0.0, glow)
			c.pal.apply_to(c.vol)
		c.roles[name] = gn
		return
	c.roles[name] = c.g("stone")


## Metres to voxel coordinates, unrounded.
static func vox(c: PoiCanvas, p: Vector3) -> Vector3:
	return Vector3(float(c.cx) + p.x * INV, float(c.gy) + p.y * INV, float(c.cz) + p.z * INV)


## An upright box in metres. how: fill (one shade), bands (planks, logs), courses (masonry).
static func box(c: PoiCanvas, r: String, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, how := "fill") -> void:
	var i0 := c.vi(x0)
	var i1 := maxi(c.vi(x1) - 1, i0)
	var k0 := c.vk(z0)
	var k1 := maxi(c.vk(z1) - 1, k0)
	var a := c.vy(y0)
	var b := maxi(c.vy(y1) - 1, a)
	match how:
		"bands":
			c.bands(r, i0, a, k0, i1, b, k1, 2)
		"courses":
			c.courses(r, i0, a, k0, i1, b, k1)
		_:
			c.fill(r, i0, a, k0, i1, b, k1)


static func cut(c: PoiCanvas, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	c.clear(c.vi(x0), c.vy(y0), c.vk(z0), maxi(c.vi(x1) - 1, c.vi(x0)), maxi(c.vy(y1) - 1, c.vy(y0)), maxi(c.vk(z1) - 1, c.vk(z0)))


## A set square: an origin in metres and a turn. Local axes: x across, y up, z along (+z the front).
class Frame:
	extends RefCounted
	var c: PoiCanvas
	var at: Vector3
	var b: Basis
	var inv: Basis
	var shade_salt := 0
	var one_shade := false                 # the shade by the salt alone, whatever the place

	func _init(p_c: PoiCanvas, p_at: Vector3, p_b := Basis.IDENTITY) -> void:
		c = p_c
		at = p_at
		b = p_b.orthonormalized()
		inv = b.transposed()

	func w(p: Vector3) -> Vector3:
		return at + b * p

	func sub(p: Vector3, turn := Basis.IDENTITY) -> Frame:
		return Frame.new(c, w(p), b * turn)

	## An oriented box between two local corners, in one shade of `role` ("" cuts it away; `only_air` keeps what is).
	func box(role: String, p0: Vector3, p1: Vector3, only_air := false) -> void:
		var mid := (p0 + p1) * 0.5
		shade_salt += 1
		var id_v := 0 if role == "" else (c.shade(role, shade_salt, 5, 3) if one_shade else c.shade(role, int(mid.x * 9.0) + shade_salt, int(mid.y * 9.0), int(mid.z * 9.0)))
		run(id_v, w(mid), b, (p1 - p0).abs() * 0.5, only_air)

	## Boards side by side: the box split along `axis` (0 x, 1 y, 2 z) every `width` m, each its own shade; `gone` 0..1
	## of them missing, `short` 0..1 how much a broken one may lose along `along`.
	func boards(role: String, p0: Vector3, p1: Vector3, axis: int, width := 0.25, gone := 0.0, short := 0.0, along := -1) -> void:
		var n := maxi(int(roundf((p1[axis] - p0[axis]) / width)), 1)
		for q in n:
			if gone > 0.0 and c.r01() < gone:
				continue
			var a := p0
			var e := p1
			a[axis] = lerpf(p0[axis], p1[axis], float(q) / float(n))
			e[axis] = lerpf(p0[axis], p1[axis], float(q + 1) / float(n))
			if short > 0.0 and along >= 0 and c.r01() < short:
				var t := c.rrange(0.25, 0.8)
				if c.r01() < 0.5:
					a[along] = lerpf(p0[along], p1[along], 1.0 - t)
				else:
					e[along] = lerpf(p0[along], p1[along], t)
			box(role, a, e)

	## Courses of stones in the frame: a wall leans whole. `keep` (0..1) is how much of its height stands.
	func masonry(role: String, p0: Vector3, p1: Vector3, course := 0.5, block := 1.1) -> void:
		var along := 0 if absf(p1.x - p0.x) >= absf(p1.z - p0.z) else 2
		var y := p0.y
		var row := 0
		while y < p1.y - 0.01:
			var ye := minf(y + course, p1.y)
			var s := p0[along] - (block * 0.5 if (row & 1) == 1 else 0.0)
			while s < p1[along] - 0.01:
				var e := minf(s + block * (0.8 + 0.4 * c.h(int(s * 8.0), row, 5)), p1[along])
				if p1[along] - e < 0.15:
					e = p1[along]
				var a := Vector3(p0.x, y, p0.z)
				var z := Vector3(p1.x, ye, p1.z)
				a[along] = maxf(s, p0[along])
				z[along] = e
				if e > a[along]:
					# Most stones are of one cut; every third or so is not.
					one_shade = c.h(int(s * 8.0), row, 11) < 0.62
					shade_salt = -1 if one_shade else shade_salt
					box(role, a, z)
					one_shade = false
				s = e
			y = ye
			row += 1

	## A squared timber between two local points, `t` m thick.
	func bar(role: String, a: Vector3, z: Vector3, t := 0.125, only_air := false) -> void:
		var d := z - a
		var ln := d.length()
		if ln < 0.01:
			return
		var f := d / ln
		var up := Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT
		var xx := up.cross(f).normalized()
		var bb := b * Basis(xx, f.cross(xx), f)
		shade_salt += 1
		run(0 if role == "" else c.shade(role, int(a.x * 9.0) + shade_salt, int(a.y * 9.0), int(z.z * 9.0)), w((a + z) * 0.5), bb, Vector3(t * 0.5, t * 0.5, ln * 0.5 + 0.02), only_air)

	## The one filler: an oriented box, centre in metres, half sizes in metres, row by row along X.
	func run(id_v: int, centre: Vector3, bb: Basis, half: Vector3, only_air := false) -> void:
		var m := Vector3(float(c.cx) + centre.x * 8.0, float(c.gy) + centre.y * 8.0, float(c.cz) + centre.z * 8.0)
		var ax: Array[Vector3] = [bb.x, bb.y, bb.z]
		var hh := PackedFloat32Array([0.0, 0.0, 0.0])
		var ext := Vector3.ZERO
		for q in 3:
			var n := ax[q].abs()
			# Never thinner than a layer that is joined by faces.
			hh[q] = maxf(half[q] * 8.0, 0.5 * (n.x + n.y + n.z) + 0.001)
			ext += n * hh[q]
		var y0 := maxi(int(ceil(m.y - ext.y - 0.5)), 0)
		var y1 := mini(int(floor(m.y + ext.y - 0.5)), c.sy - 2)
		var k0 := maxi(int(ceil(m.z - ext.z - 0.5)), PoiCanvas.BORDER)
		var k1 := mini(int(floor(m.z + ext.z - 0.5)), c.sz - 1 - PoiCanvas.BORDER)
		var v := c.vol
		var tell := id_v != 0 and PoiGem.leans(bb, half * 8.0)
		var cells := PackedInt32Array()
		for y in range(y0, y1 + 1):
			var dy := float(y) + 0.5 - m.y
			for k in range(k0, k1 + 1):
				var dz := float(k) + 0.5 - m.z
				var lo := -ext.x
				var hi := ext.x
				for q2 in 3:
					var a := ax[q2]
					var base := a.y * dy + a.z * dz
					if absf(a.x) < 0.0001:
						if absf(base) > hh[q2]:
							hi = lo - 1.0
							break
						continue
					var t0 := (-hh[q2] - base) / a.x
					var t1 := (hh[q2] - base) / a.x
					lo = maxf(lo, minf(t0, t1))
					hi = minf(hi, maxf(t0, t1))
				if hi < lo:
					continue
				var i0 := maxi(int(ceil(m.x + lo - 0.5)), PoiCanvas.BORDER)
				var i1 := mini(int(floor(m.x + hi - 0.5)), c.sx - 1 - PoiCanvas.BORDER)
				if i0 > i1:
					continue
				if only_air:
					for i in range(i0, i1 + 1):
						if v.get_voxel(i, y, k) == 0:
							v.set_voxel(i, y, k, id_v)
							if tell:
								cells.append(PoiGem.cell(c, i, y, k))
				else:
					v.fill_box(Vector3i(i0, y, k), Vector3i(i1, y, k), id_v)
					if tell:
						for i in range(i0, i1 + 1):
							cells.append(PoiGem.cell(c, i, y, k))
		if tell:
			PoiGem.slab(c, id_v, m, bb, half * 8.0, cells)


# ------------------------------------------------------------------ ships

## A hull's lines. `len`, `beam`, `depth` (keel to rail amidships) in metres; `sheer` how much the rail rises to the
## ends; `full` how bluff she is (2 fine, 5 bluff); `rake` how far stem and stern reach out over the keel's ends.
class Lines:
	extends RefCounted
	var ln := 20.0
	var beam := 6.0
	var depth := 4.0
	var sheer := 1.2
	var full := 3.0
	var rake := 1.6
	var flat := 0.42          # the section: small is a flat floor and full bilges, near 1 is a V

	func rail(u: float) -> float:
		return depth + sheer * u * u

	func half(u: float, h: float) -> float:
		var p := maxf(1.0 - pow(absf(u), full), 0.0)
		return maxf(beam * 0.5 * pow(p, 0.55) * pow(maxf(h, 0.0), flat) * (0.94 + 0.06 * h), 0.06)

	## A point of the skin: u -1 stern .. 1 bow, h 0 keel .. 1 rail, side -1 or 1.
	func at(u: float, h: float, side: float) -> Vector3:
		return Vector3(side * half(u, h), h * rail(u), u * (ln * 0.5 - rake + rake * sqrt(maxf(h, 0.0))))

	## Half the breadth at a height in metres over the keel.
	func half_at(u: float, y: float) -> float:
		return half(u, clampf(y / rail(u), 0.0, 1.0))


## The planked skin from u0 to u1, two voxels thick, strakes of 0.3 m. `holes(u, h, side) -> bool` true where a plank is
## gone. Ribs every `rib` m stand whether planked or not, up to `rib_top` of the height.
static func skin(f: Frame, l: Lines, r: String, u0: float, u1: float, holes: Callable, rib := 0.75, wet := "", wet_h := 0.0, h1 := 1.0, on: PoiCanvas = null) -> void:
	var c := f.c
	var nt := maxi(int((u1 - u0) * l.ln * 0.5 * INV * 1.7), 2)
	var arc := l.depth + l.beam * 0.4
	var ns := int(arc * INV * 1.7)
	var strakes := maxi(int(arc / 0.45), 3)
	var v := c.vol
	var ribs := maxi(int((u1 - u0) * l.ln * 0.5 / rib), 1)
	var cells := PackedInt32Array()
	var over := f.b.x
	var inner := Vector3i(int(signf(over.x)), 0, 0) if absf(over.x) > absf(over.z) else Vector3i(0, 0, int(signf(over.z)))
	for t in nt + 1:
		var u := lerpf(u0, u1, float(t) / float(nt))
		for side: float in [-1.0, 1.0]:
			for s in ns + 1:
				var h := float(s) / float(ns)
				h = h * h * 0.5 + h * 0.5
				if h > h1 or bool(holes.call(u, h, side)):
					continue
				var p := l.at(u, h, side)
				var st := int(h * float(strakes))
				var but := int(p.z / 5.0 + float(st % 3) * 0.33 + 9.0)
				var id_v := c.shade(r if wet == "" or p.y > wet_h + 0.25 * sin(p.z * 1.3) else wet, st, but, int(side))
				var g := vox(c, f.w(p))
				var at := Vector3i(int(floorf(g.x)), int(floorf(g.y)), int(floorf(g.z)))
				if at.y < c.gy - 1:
					continue                         # what the earth holds nobody sees
				v.set_voxel(at.x, at.y, at.z, id_v)
				cells.append(PoiGem.cell(c, at.x, at.y, at.z))
				at -= inner * int(side)
				v.set_voxel(at.x, at.y, at.z, id_v)
				cells.append(PoiGem.cell(c, at.x, at.y, at.z))
	_strakes(f, l, r, u0, u1, h1, holes, wet, wet_h, strakes, cells)
	# Ribs lie inside the skin: seen through its holes, and in nobody's way (`on`: the canvas they are drawn on).
	var rf := f if on == null else Frame.new(on, f.at, f.b)
	for q2 in ribs + 1:
		frame_rib(rf, l, lerpf(u0, u1, float(q2) / float(ribs)), h1)


## The same skin told as what it is: planks from end to end, each lapped over the one below it (PoiGem).
static func _strakes(f: Frame, l: Lines, r: String, u0: float, u1: float, high: float, holes: Callable, wet: String, wet_h: float, strakes: int, cells: PackedInt32Array) -> void:
	var c := f.c
	var n := maxi(int((u1 - u0) * l.ln * 0.5 / 0.3), 2)
	var strips: Array = []
	var all := PackedInt32Array(c.ids(r))
	if wet != "":
		all.append_array(PackedInt32Array(c.ids(wet)))
	for side: float in [-1.0, 1.0]:
		for st in ceili(float(strakes) * high - 0.01):
			var h0 := float(st) / float(strakes)
			var h1 := minf(float(st + 1) / float(strakes), high)
			var hm := (h0 + h1) * 0.5
			var lo := PackedVector3Array()
			var hi := PackedVector3Array()
			var back := PackedVector3Array()
			var ids := PackedInt32Array()
			for t in n + 1:
				var u := lerpf(u0, u1, float(t) / float(n))
				var a := vox(c, f.w(l.at(u, h0, side)))
				var b := vox(c, f.w(l.at(u, h1, side)))
				var on := vox(c, f.w(l.at(minf(u + 0.02, 1.0), hm, side))) - vox(c, f.w(l.at(maxf(u - 0.02, -1.0), hm, side)))
				var out := on.cross(b - a).normalized()
				if out.dot(f.b.x * side) < 0.0:
					out = -out
				lo.append(a + out * 0.75)                               # its foot stands out over the head of the one below
				hi.append(b + out * 0.25)
				back.append(-out * 1.25)
				var um := minf(u + (u1 - u0) * 0.5 / float(n), u1)
				var p := l.at(um, hm, side)
				var there := t < n and not bool(holes.call(um, hm, side)) and vox(c, f.w(p)).y >= float(c.gy - 2)
				ids.append(c.shade(r if wet == "" or p.y > wet_h + 0.25 * sin(p.z * 1.3) else wet, st, int(p.z / 5.0 + float(st % 3) * 0.33 + 9.0), int(side)) if there else 0)
			strips.append({"lo": lo, "hi": hi, "back": back, "ids": ids})
	PoiGem.planks(c, strips, all, cells)


## One rib, keel to rail on both sides, a hand thick inside the skin.
static func frame_rib(f: Frame, l: Lines, u: float, top := 1.0, side_only := 0.0, r := "timber") -> void:
	for side: float in [-1.0, 1.0]:
		if side_only != 0.0 and side != side_only:
			continue
		var prev := Vector3(0.0, 0.0, l.at(u, 0.0, side).z)
		var n := 4
		for s in range(1, n + 1):
			var h := top * pow(float(s) / float(n), 1.4)
			var p := l.at(u, h, side) - Vector3(side * 0.12, 0.0, 0.0)
			f.bar(r, prev, p, 0.2)
			prev = p


## A deck at `y` m over the keel from u0 to u1, planks along the ship; `holes(u, x) -> bool`.
static func deck(f: Frame, l: Lines, r: String, y: float, u0: float, u1: float, holes: Callable) -> void:
	var c := f.c
	var n := maxi(int((u1 - u0) * l.ln * 0.5 * INV * 1.7), 2)
	var n_up := f.b.y.abs()
	var thick := 2 if n_up.x + n_up.y + n_up.z > 1.05 else 1
	var cells := PackedInt32Array()
	for t in n + 1:
		var u := lerpf(u0, u1, float(t) / float(n))
		var hw := l.half_at(u, y)
		var z := l.at(u, clampf(y / l.rail(u), 0.0, 1.0), 1.0).z
		var m := maxi(int(hw * 2.0 * INV * 1.7), 1)
		for s in m + 1:
			var x := lerpf(-hw, hw, float(s) / float(m))
			if bool(holes.call(u, x)):
				continue
			var id_v := c.shade(r, int(floorf(x / 0.25)) + 50, int(floorf(z / 5.0 + float(int(floorf(x / 0.25)) & 1) * 0.5)) + 50, 9)
			for q in thick:
				var g := vox(c, f.w(Vector3(x, y - float(q) * 0.07, z)))
				if g.y < float(c.gy - 1):
					continue
				c.vol.set_voxel(int(floorf(g.x)), int(floorf(g.y)), int(floorf(g.z)), id_v)
				cells.append(PoiGem.cell(c, int(floorf(g.x)), int(floorf(g.y)), int(floorf(g.z))))
	if thick == 1:
		return
	# Heeled over: boards from end to end, no flight of stairs.
	var strips: Array = []
	var wide := l.beam * 0.5
	var seg := maxi(int((u1 - u0) * l.ln * 0.5 / 0.4), 1)
	for bi in range(int(floorf(-wide / 0.25)), int(ceilf(wide / 0.25))):
		var lo := PackedVector3Array()
		var hi := PackedVector3Array()
		var back := PackedVector3Array()
		var ids := PackedInt32Array()
		var xm := (float(bi) + 0.5) * 0.25
		for t in seg + 1:
			var u := lerpf(u0, u1, float(t) / float(seg))
			var hw := l.half_at(u, y)
			var z := l.at(u, clampf(y / l.rail(u), 0.0, 1.0), 1.0).z
			lo.append(vox(c, f.w(Vector3(clampf(float(bi) * 0.25, -hw, hw), y, z))) + f.b.y * 0.5)
			hi.append(vox(c, f.w(Vector3(clampf(float(bi + 1) * 0.25 - 0.012, -hw, hw), y, z))) + f.b.y * 0.5)
			back.append(-f.b.y * 0.9)
			var um := minf(u + (u1 - u0) * 0.5 / float(seg), u1)
			var there := t < seg and absf(xm) < l.half_at(um, y) + 0.1 and not bool(holes.call(um, clampf(xm, -hw, hw)))
			ids.append(c.shade(r, bi + 50, int(floorf(z / 5.0 + float(bi & 1) * 0.5)) + 50, 9) if there else 0)
		strips.append({"lo": lo, "hi": hi, "back": back, "ids": ids})
	PoiGem.planks(c, strips, PackedInt32Array(c.ids(r)), cells)


# ------------------------------------------------------------------ houses

## How the land's people close a wall: "framed" (plaster between timbers), "stone", or "boards".
static func wall_way(c: PoiCanvas) -> String:
	var g := String(c.g("wall"))
	if g in ["plast", "whitewash", "daub", "limewash_ochre", "limewash_pink", "felt"]:
		return "framed"
	if g in ["plank", "logwall", "bamboo", "oak", "canvas"]:
		return "boards"
	return "stone"


## How steeply they roof (rise per run), and whether the ridge sweeps up to its ends.
static func pitch(c: PoiCanvas) -> float:
	return clampf(float(c.style.get("pitch", 1.0)), 0.55, 1.35)


static func swept(c: PoiCanvas) -> bool:
	return String((c.style.get("motif", {}) as Dictionary).get("gable", "")).contains("swept")


## One wall between two local corners on the frame's floor line, `hv` high, with openings [[from, to, y0, y1] (m along
## it)]. It is drawn in their way of building; `gone` tears boards out of it or eats its top.
static func wall(f: Frame, a: Vector3, b: Vector3, hv: float, openings: Array = [], gone := 0.0, thick := 0.25) -> void:
	var c := f.c
	var d := b - a
	var ln := d.length()
	var s := f.sub(a, Basis(Vector3.UP, atan2(-d.z, d.x)))
	var t := thick * 0.5
	match wall_way(c):
		"stone":
			var y := 0.0
			var row := 0
			while y < hv - 0.05:
				var x := -0.35 if (row & 1) == 1 else 0.0
				while x < ln - 0.05:
					var e := minf(x + 0.6 + 0.3 * c.h(int(x * 8.0), row, 5), ln)
					var top_gone := gone * hv * VoxelVolume.value_noise((x + a.x) * 0.9, a.z, c.seed_v + 31)
					if y < hv - top_gone:
						s.box("wall", Vector3(maxf(x, 0.0), y, -t * 1.3), Vector3(e, minf(y + 0.375, hv), t * 1.3))
					x = e
				y += 0.375
				row += 1
		"framed":
			s.box("wall", Vector3(0.0, 0.0, -t), Vector3(ln, hv, t))
			var n := maxi(int(roundf(ln / 1.2)), 1)
			for q in n + 1:
				var x2 := clampf(ln * float(q) / float(n), 0.1, ln - 0.1)
				if gone > 0.0 and q < n and c.r01() < gone * 0.6:
					# The daub has fallen out of the bay.
					s.box("", Vector3(x2 + 0.1, hv * c.rrange(0.1, 0.4), -0.4), Vector3(ln * float(q + 1) / float(n) - 0.1, hv - 0.2, 0.4))
				s.box("timber", Vector3(x2 - 0.1, 0.0, -t - 0.06), Vector3(x2 + 0.1, hv, t + 0.06))
			for yy: float in [0.1, hv * 0.5, hv - 0.1]:
				s.bar("timber", Vector3(0.0, yy, 0.0), Vector3(ln, yy, 0.0), thick + 0.12)
			s.bar("timber", Vector3(0.1, hv * 0.5, t), Vector3(minf(1.2, ln * 0.5), hv - 0.1, t), 0.14)
			s.bar("timber", Vector3(ln - 0.1, hv * 0.5, t), Vector3(ln - minf(1.2, ln * 0.5), hv - 0.1, t), 0.14)
		_:
			s.boards("wall", Vector3(0.0, 0.0, -t * 0.5), Vector3(ln, hv, t * 0.5), 0, 0.25, gone * 0.45, gone * 0.4, 1)
			for yy2: float in [0.12, hv - 0.1]:
				s.bar("timber", Vector3(0.0, yy2, 0.0), Vector3(ln, yy2, 0.0), thick)
			for x3: float in [0.1, ln - 0.1]:
				s.bar("timber", Vector3(x3, 0.0, 0.0), Vector3(x3, hv, 0.0), thick)
	for o: Array in openings:
		s.box("", Vector3(o[0], o[2], -0.5), Vector3(o[1], o[3], 0.5))
		if wall_way(c) != "stone":
			for x4: float in [float(o[0]) - 0.06, float(o[1]) + 0.06]:
				s.bar("timber", Vector3(x4, o[2], 0.0), Vector3(x4, o[3], 0.0), thick)
		s.bar("timber", Vector3(float(o[0]) - 0.1, float(o[3]) + 0.06, 0.0), Vector3(float(o[1]) + 0.1, float(o[3]) + 0.06, 0.0), thick)


## A gabled roof over w x d (m) from the eaves line y, its ridge along local x: rafters, ridge and a skin laid in
## patches of which `gone` 0..1 are missing. `shut`: nobody comes in; its attic is one darkness, seen through the holes. `keep(x, side, down) -> bool` may hold or tear patches of its own (null).
static func gable_roof(f: Frame, w: float, d: float, y: float, gone: float, eave := 0.45, keep := Callable(), shut := false) -> float:
	var c := f.c
	var pt := pitch(c)
	var rise := d * 0.5 * pt
	var run := d * 0.5 + eave
	var hw := w * 0.5 + eave * 0.8
	var sweep := 0.9 if swept(c) else 0.0
	var ang := atan(pt)
	var ln := run / cos(ang)
	var lift := func(x: float) -> float:
		return snappedf(sweep * pow(maxf(absf(x) / hw - 0.4, 0.0) / 0.6, 1.6), 0.25)
	var nx := int(ceil(hw * 2.0 / (0.4 if sweep <= 0.0 else 0.625)))
	var salt := int(f.at.x * 7.0) + int(f.at.z * 3.0)
	if shut:
		var ny := int(ceil(rise / 0.25))
		for q0 in ny:
			var hh := rise * float(q0) / float(ny)
			var dz := (rise - hh) / pt - 0.06
			if dz > 0.1:
				f.box("dark", Vector3(-w * 0.5 + 0.06, y + hh - 0.06, -dz), Vector3(w * 0.5 - 0.06, y + hh + rise / float(ny), dz))
	# Thatch and shingle lie in courses of a hand and a half: broad steps, one shade a few courses deep. (A roof stepped at
	# every voxel shades every voxel's corner, and costs three times as much to draw.)
	var half := d * 0.5 + eave
	var high := 0.375 if pt < 1.15 and sweep <= 0.0 else 0.5         # steep thatch lies thicker
	var courses := maxi(int(roundf(half * pt / high)), 2)
	for side0: float in [-1.0, 1.0]:
		for i0 in nx:
			var xa := -hw + hw * 2.0 * float(i0) / float(nx)
			var xb := -hw + hw * 2.0 * float(i0 + 1) / float(nx)
			var up: float = lift.call((xa + xb) * 0.5)
			for q1 in courses:
				var down := (float(q1) + 0.5) / float(courses)
				var n0 := VoxelVolume.value_noise(xa * 0.75 + side0 * 20.0, floorf(down * ln / 0.5) * 0.4 + float(salt), c.seed_v + 47)
				if keep.is_valid():
					var k0: int = keep.call((xa + xb) * 0.5, side0, down)
					if k0 < 0 or (k0 == 0 and n0 < gone):
						continue
				elif n0 < gone:
					continue
				var za := half * float(q1) / float(courses)
				var zb := half * float(q1 + 1) / float(courses)
				var yt := y + rise + 0.2 + up - half * pt * float(q1) / float(courses)
				f.one_shade = true
				f.shade_salt = q1 / 4 + int(side0) * 7 + salt - 1
				f.box("roof", Vector3(xa, yt - high - 0.05, side0 * (za - 0.02)), Vector3(xb, yt, side0 * (zb + 0.04)))
				f.one_shade = false
	for side: float in [-1.0, 1.0]:
		var rows := 0
		for i in 0:
			var x0 := -hw + hw * 2.0 * float(i) / float(nx)
			var x1 := -hw + hw * 2.0 * float(i + 1) / float(nx)
			var top := f.sub(Vector3(0.0, y + rise + float(lift.call((x0 + x1) * 0.5)) + 0.1, 0.0), Basis(Vector3.RIGHT, side * ang))
			top.one_shade = true
			for r in rows:
				var s0 := ln * float(r) / float(rows)
				var s1 := ln * float(r + 1) / float(rows)
				var n := VoxelVolume.value_noise(x0 * 0.75 + side * 20.0, s0 * 0.8 + float(salt), c.seed_v + 47)
				if keep.is_valid():
					var k: int = keep.call((x0 + x1) * 0.5, side, s0 / ln)
					if k < 0 or (k == 0 and n < gone):
						continue
				elif n < gone:
					continue
				top.shade_salt = r / 3 + int(side) * 7 + salt - 1          # a shade a course: thatch and shingle lie in rows
				top.box("roof", Vector3(x0, -0.02, side * s0), Vector3(x1, 0.2, side * (s1 + 0.05)))
		var m := maxi(int(roundf(w / 1.7)), 2)
		for q in m + 1 if not shut else 0:
			var x := lerpf(-w * 0.5 + 0.1, w * 0.5 - 0.1, float(q) / float(m))
			if gone > 0.6 and c.r01() < (gone - 0.6):
				continue
			f.bar("timber", Vector3(x, y + rise + float(lift.call(x)), 0.0), Vector3(x, y - eave * pt * 0.6, side * (d * 0.5 + eave * 0.6)), 0.16)
	var prev := Vector3(-hw, y + rise + float(lift.call(-hw)) + 0.08, 0.0)
	for q2 in range(1, 9):
		var x2 := lerpf(-hw, hw, float(q2) / 8.0)
		var p := Vector3(x2, y + rise + float(lift.call(x2)) + 0.08, 0.0)
		f.bar("timber", prev, p, 0.24)
		prev = p
	for s2: float in [-1.0, 1.0]:
		f.bar("timber", Vector3(-w * 0.5, y, s2 * d * 0.5), Vector3(w * 0.5, y, s2 * d * 0.5), 0.22)
	return y + rise


## The gable's triangle over a wall's top at local x, boards upright; `door`: half width and height of a gap in it.
static func gable_end(f: Frame, x: float, d: float, y: float, gone := 0.0, door := Vector2.ZERO) -> void:
	var c := f.c
	var pt := pitch(c)
	var n := maxi(int(d / 0.4), 2)
	for q in n:
		var z0 := -d * 0.5 + d * float(q) / float(n)
		var z1 := z0 + d / float(n)
		var hv := (d * 0.5 - absf((z0 + z1) * 0.5)) * pt
		if hv < 0.1 or c.r01() < gone:
			continue
		var y0 := y
		if door.x > 0.0 and absf((z0 + z1) * 0.5) < door.x:
			y0 = y + door.y
			if y0 >= y + hv:
				continue
		f.box("plank", Vector3(x - 0.08, y0, z0), Vector3(x + 0.08, y + hv, z1))
	f.bar("timber", Vector3(x, y, -d * 0.5), Vector3(x, y, d * 0.5) if door.x <= 0.0 else Vector3(x, y, -door.x), 0.2)
	if door.x > 0.0:
		f.bar("timber", Vector3(x, y, door.x), Vector3(x, y, d * 0.5), 0.2)


## A way up or down, wide enough and no riser over one voxel, for that is what the hero's feet take (docs/cloud/y/BODIES.md,
## "Steps"): from a to b, the points being the tops one stands on. Boards `thick` voxels deep, or with `solid` a bank or a
## stair of that role down to the ground.
static func ramp(c: PoiCanvas, r: String, a: Vector3, b: Vector3, wide: float, thick := 2, solid := false) -> void:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var ln := d.length()
	if ln < 0.05:
		return
	d /= ln
	var hw := wide * 0.5
	var pad := hw + 0.1
	for k in range(c.vk(minf(a.z, b.z) - pad), c.vk(maxf(a.z, b.z) + pad) + 1):
		for i in range(c.vi(minf(a.x, b.x) - pad), c.vi(maxf(a.x, b.x) + pad) + 1):
			var p := Vector2((float(i - c.cx) + 0.5) * S - a.x, (float(k - c.cz) + 0.5) * S - a.z)
			var t := p.dot(d)
			if t < -0.01 or t > ln + 0.01 or absf(p.x * d.y - p.y * d.x) > hw:
				continue
			var y := c.gy + int(roundf(lerpf(a.y, b.y, t / ln) * INV)) - 1
			if y < c.gy - 1:
				continue
			c.fill_id(c.shade(r, int(t / 0.1875) / (6 if solid else 3), 3, 1), i, c.gy if solid else maxi(y - thick + 1, 1), k, i, maxi(y, c.gy - 1), k)


## Boards on posts from a to b (metres, their tops at the points' y, the same at both ends), `wide` m; the posts go down to
## `bed`. `gone` of the boards have lost an end, never so much that a man cannot pass.
static func boardwalk(c: PoiCanvas, a: Vector3, b: Vector3, wide: float, bed: float, gone := 0.0) -> void:
	var d := b - a
	var ln := Vector2(d.x, d.z).length()
	if ln < 0.1:
		return
	var f := Frame.new(c, Vector3(a.x, 0.0, a.z), Basis(Vector3.UP, atan2(d.x, d.z)))
	var n := maxi(int(roundf(ln / 0.375)), 1)
	for q in n:
		var x0 := -wide * 0.5 - (0.125 if q % 3 == 1 else 0.0)
		var x1 := wide * 0.5 + (0.125 if q % 4 == 2 else 0.0)
		if c.r01() < gone:
			if q % 2 == 0:
				x0 += 0.375
			else:
				x1 -= 0.375
		f.one_shade = true                                   # a run of boards from one tree
		f.shade_salt = q / 5 - 1
		f.box("plank", Vector3(x0, a.y - 0.125, ln * float(q) / float(n)), Vector3(x1, a.y, ln * float(q + 1) / float(n)))
	f.one_shade = false
	var m := maxi(int(roundf(ln / 3.0)), 1)
	for s: float in [-1.0, 1.0]:
		f.box("timber", Vector3(s * wide * 0.36 - 0.07, a.y - 0.3, 0.0), Vector3(s * wide * 0.36 + 0.07, a.y - 0.125, ln))
		for q2 in m + 1:
			f.box("timber", Vector3(s * (wide * 0.5 - 0.1) - 0.1, bed, ln * float(q2) / float(m) - 0.1), Vector3(s * (wide * 0.5 - 0.1) + 0.1, a.y - 0.125, ln * float(q2) / float(m) + 0.1))


## An open boat, `ln` m long, on whatever the frame says: skin, ribs, thwarts.
static func skiff(f: Frame, ln: float, gone := 0.0) -> void:
	var l := Lines.new()
	l.ln = ln
	l.beam = ln * 0.32
	l.depth = 0.55
	l.sheer = 0.3
	l.full = 2.4
	l.rake = 0.3
	l.flat = 0.5
	var c := f.c
	var salt := c.seed_v + int(f.at.x * 5.0)
	skin(f, l, "plank", -1.0, 1.0, func(u: float, h: float, side: float) -> bool:
		return VoxelVolume.value_noise(u * 6.0 + side * 9.0, h * 3.0, salt) < gone, 0.6)
	for u: float in [-0.45, 0.1, 0.55]:
		var hw := l.half(u, 0.7)
		f.box("plank", Vector3(-hw, 0.34, l.at(u, 0.7, 1.0).z - 0.12), Vector3(hw, 0.44, l.at(u, 0.7, 1.0).z + 0.12))


## A bare tree with its root at `y`, leaning by `lean`.
static func snag(c: PoiCanvas, x: float, y: float, z: float, hv: float, lean := Vector3.ZERO, r := "deadwood") -> void:
	var a := vox(c, Vector3(x, y, z))
	var b := vox(c, Vector3(x, y + hv, z) + lean)
	c.taper(r, a, b, 2.6, 0.9)
	for q in c.rint(4, 6):
		var t := c.rrange(0.4, 0.92)
		var from := a.lerp(b, t)
		var ang := c.rrange(0.0, TAU)
		var ln := hv * INV * c.rrange(0.18, 0.36) * (1.2 - t * 0.5)
		var to := from + Vector3(cos(ang) * ln, ln * 0.65, sin(ang) * ln)
		c.taper(r, from, to, 1.4, 0.7)
		for w in 2:
			var a2 := ang + c.rrange(-1.0, 1.0)
			c.taper(r, from.lerp(to, 0.6), from.lerp(to, 0.6) + Vector3(cos(a2) * ln * 0.5, ln * 0.3, sin(a2) * ln * 0.5), 0.9, 0.6)


# ------------------------------------------------------------------ ground and small things

## Ground raised by a shape in metres (`top(x, z) -> float`, the height in m; 0 or less: nothing): sand, silt, snow, a
## dune, a rock. `under`: the role below the skin. Only air is filled, so it lies against what stands there already.
static func swell(c: PoiCanvas, r: String, under: String, x0: float, z0: float, x1: float, z1: float, top: Callable, deep := 0.0) -> void:
	var a := c.ids(r)
	var b := c.ids(under)
	for k in range(maxi(c.vk(z0), PoiCanvas.BORDER), mini(c.vk(z1), c.sz - 1 - PoiCanvas.BORDER) + 1):
		for i in range(maxi(c.vi(x0), PoiCanvas.BORDER), mini(c.vi(x1), c.sx - 1 - PoiCanvas.BORDER) + 1):
			var hv: float = top.call((float(i - c.cx) + 0.5) * S, (float(k - c.cz) + 0.5) * S)
			var n := int(roundf(hv * INV))
			if n <= int(-deep * INV):
				continue
			var base := c.gy - int(deep * INV)
			var y1 := mini(c.gy + n - 1, c.sy - 3)
			if y1 < base:
				continue
			var noise := VoxelVolume.value_noise(float(i) / 5.0, float(k) / 5.0, c.seed_v + 3)
			var id_t: int = a[clampi(int(noise * float(a.size())), 0, a.size() - 1)]
			var id_u: int = b[int(c.h(i / 3, k / 3, 7) * float(b.size())) % b.size()]
			if c.vol.get_column_top(i, k) < base:
				if y1 - 2 >= base:
					c.vol.fill_column(i, k, base, y1 - 2, id_u)
				c.vol.fill_column(i, k, maxi(y1 - 1, base), y1, id_t)
			else:
				for y in range(base, y1 + 1):
					if c.vol.get_voxel(i, y, k) == 0:
						c.vol.set_voxel(i, y, k, id_t if y >= y1 - 1 else id_u)
			c.raise(i, k, y1 + 1)


## Living rock raised over a rectangle: `top(x, z) -> float` its height in m (0 or less: none). Broken in beds of a third
## of a metre, turf where it is nearly level, bare where it is steep; `trod(x, z) -> bool` where feet have worn it.
static func crag(c: PoiCanvas, x0: float, z0: float, x1: float, z1: float, top: Callable, trod := Callable(), rock := "rubble", turf := "ground") -> void:
	var i0 := maxi(c.vi(x0), PoiCanvas.BORDER + 1)
	var i1 := mini(c.vi(x1), c.sx - 2 - PoiCanvas.BORDER)
	var k0 := maxi(c.vk(z0), PoiCanvas.BORDER + 1)
	var k1 := mini(c.vk(z1), c.sz - 2 - PoiCanvas.BORDER)
	var w := i1 - i0 + 3
	var tops := PackedInt32Array()
	tops.resize(w * (k1 - k0 + 3))
	for k in range(k0, k1 + 1):
		for i in range(i0, i1 + 1):
			var hv: float = top.call((float(i - c.cx) + 0.5) * S, (float(k - c.cz) + 0.5) * S)
			tops[(i - i0 + 1) + (k - k0 + 1) * w] = clampi(int(roundf(hv * INV)), 0, c.sy - c.gy - 4)
	_no_pits(tops, w, k1 - k0 + 3)
	var ids_r := c.ids(rock)
	var ids_t := c.ids(turf)
	var ids_p := c.ids("path")
	var v := c.vol
	for k in range(k0, k1 + 1):
		for i in range(i0, i1 + 1):
			var at := (i - i0 + 1) + (k - k0 + 1) * w
			var n := tops[at]
			if n <= 0:
				continue
			var lo := mini(mini(tops[at - 1], tops[at + 1]), mini(tops[at - w], tops[at + w]))
			var y0 := c.gy
			var bare := maxi(mini(lo, n) - 1, 0)
			if bare > 0:
				v.fill_column(i, k, y0, y0 + bare - 1, ids_r[0])
			var y := bare
			while y < n:
				var bed := (y + int(VoxelVolume.value_noise(float(i) / 14.0, float(k) / 14.0, c.seed_v + 7) * 6.0)) / 4
				var ye := mini(n, (bed + 1) * 4 - int(VoxelVolume.value_noise(float(i) / 14.0, float(k) / 14.0, c.seed_v + 7) * 6.0))
				ye = maxi(ye, y + 1)
				v.fill_column(i, k, y0 + y, y0 + ye - 1, ids_r[int(c.h(bed, (i + bed * 5) / 40, (k + bed * 3) / 40) * float(ids_r.size())) % ids_r.size()])
				y = ye
			if n - lo <= 3:
				var p := c.at_m(i, 0, k)
				if trod.is_valid() and bool(trod.call(p.x, p.z)):
					v.set_voxel(i, y0 + n - 1, k, ids_p[int(c.h(i / 2, k / 2, 3) * float(ids_p.size())) % ids_p.size()])
				else:
					v.set_voxel(i, y0 + n - 1, k, ids_t[int(VoxelVolume.value_noise(float(i) / 12.0, float(k) / 12.0, c.seed_v) * float(ids_t.size())) % ids_t.size()])
			c.raise(i, k, y0 + n)


## A rock keeps no hole deeper than a man steps out of (a foot): every hollow is filled to its lowest rim less
## that. Heights on a grid `w` broad; looked at by the quarter metre.
static func _no_pits(tops: PackedInt32Array, w: int, d: int) -> void:
	var nx := w / 2
	var nz := d / 2
	var fill := PackedInt32Array()
	fill.resize(nx * nz)
	for q in nz:
		for p in nx:
			fill[p + q * nx] = tops[p * 2 + q * 2 * w] if p == 0 or q == 0 or p == nx - 1 or q == nz - 1 else 100000
	for turn in 12:
		var moved := false
		var back := (turn & 1) == 1
		for a in range(nz - 2, 0, -1) if back else range(1, nz - 1):
			for b in range(nx - 2, 0, -1) if back else range(1, nx - 1):
				var at: int = b + a * nx
				var own := tops[int(b) * 2 + int(a) * 2 * w]
				var was := fill[at]
				if was == own:
					continue
				var to := maxi(own, mini(mini(fill[at - 1], fill[at + 1]), mini(fill[at - nx], fill[at + nx])))
				if to < was:
					fill[at] = to
					moved = true
		if not moved:
			break
	for q2 in nz * 2:
		for p2 in nx * 2:
			var f := fill[p2 / 2 + (q2 / 2) * nx]
			if f < 100000 and tops[p2 + q2 * w] < f - 3:
				tops[p2 + q2 * w] = f - 3


## How far (x, z) lies from a way through points (metres; y their height): [distance, the way's height there].
static func along(way: Array[Vector3], x: float, z: float) -> Vector2:
	var best := Vector2(INF, 0.0)
	var p := Vector2(x, z)
	for q in way.size() - 1:
		var a := Vector2(way[q].x, way[q].z)
		var b := Vector2(way[q + 1].x, way[q + 1].z)
		var d := b - a
		var t := clampf((p - a).dot(d) / maxf(d.length_squared(), 0.0001), 0.0, 1.0)
		var e := p.distance_to(a + d * t)
		if e < best.x:
			best = Vector2(e, lerpf(way[q].y, way[q + 1].y, t))
	return best


## A shelter of poles with one slope: `w` along local x, open at +z, its back to the wind. `skin`: canvas, hide or brush.
static func lean_to(f: Frame, w: float, d: float, hv: float, skin_role: String, gone := 0.0, bed := true) -> void:
	var c := f.c
	var ang := atan2(hv - 0.35, d)
	for q in 3:
		var x := (float(q) - 1.0) * (w * 0.5 - 0.1)
		f.bar("timber", Vector3(x, -0.2, d * 0.5), Vector3(x + c.rrange(-0.05, 0.05), hv + 0.12, d * 0.5), 0.15)
		f.bar("timber", Vector3(x, 0.2, -d * 0.5 - 0.15), Vector3(x, hv + 0.1, d * 0.5 + 0.12), 0.13)
	f.bar("timber", Vector3(-w * 0.5 - 0.2, hv, d * 0.5), Vector3(w * 0.5 + 0.2, hv, d * 0.5), 0.16)
	f.bar("timber", Vector3(-w * 0.5, 0.05, -d * 0.5 - 0.1), Vector3(w * 0.5, 0.05, -d * 0.5 - 0.1), 0.2)
	var s := f.sub(Vector3(0.0, 0.3, -d * 0.5 - 0.1), Basis(Vector3.RIGHT, -ang))
	var ln := d / cos(ang) + 0.45
	var nx := maxi(int(w / 0.5), 2)
	var nz := maxi(int(ln / 0.5), 2)
	for i in nx:
		for j in nz:
			if VoxelVolume.value_noise(float(i) * 0.6 + f.at.x, float(j) * 0.6 + f.at.z, c.seed_v + 83) < gone:
				continue
			var t := 0.02 + (0.1 * float((i / 2 + j / 2) & 1) if skin_role in ["leaf", "straw", "deadwood"] else 0.0)
			s.box(skin_role, Vector3(-w * 0.5 + w * float(i) / float(nx), 0.02, ln * float(j) / float(nz)), Vector3(-w * 0.5 + w * float(i + 1) / float(nx), 0.12 + t, ln * float(j + 1) / float(nz)))
	if bed:
		f.box("straw", Vector3(-w * 0.5 + 0.3, 0.0, -d * 0.5 + 0.2), Vector3(-0.15, 0.12, d * 0.5 - 0.3))
		if gone < 0.5:
			f.box("hide", Vector3(-w * 0.5 + 0.35, 0.12, -d * 0.5 + 0.3), Vector3(-0.2, 0.25, 0.1))
			f.box("cloth", Vector3(0.25, 0.0, -d * 0.5 + 0.3), Vector3(w * 0.5 - 0.3, 0.2, 0.0))


## The way in from the front, x across and z0..z1 along: trodden earth flush with the grass, frayed at its rim. (Where
## the land falls away under a level body, its bank goes down by itself.)
static func tread(c: PoiCanvas, spec: Dictionary, x: float, z0: float, z1: float, hw: float) -> void:
	var land: PackedInt32Array = c.get_meta(&"land", PackedInt32Array())
	for k in range(c.vk(z0), c.vk(z1)):
		var zz := (float(k - c.cz) + 0.5) * S
		var open := String(PoiBody.row(String(spec["kind"])).get("lay", "level")) == "open"
		if not open and zz > z1 - 3.0 and PoiBody.land_at(spec, x, zz) < -0.15:
			break                                   # here the bank begins
		for i in range(c.vi(x - hw), c.vi(x + hw)):
			var u := absf((float(i - c.cx) + 0.5) * S - x) / hw
			var ends := maxf(1.0 - (zz - z0) / 1.2, 0.0) + maxf(1.0 - (z1 - zz) / 1.6, 0.0)
			if u * u * 0.9 + ends * 0.7 + (VoxelVolume.value_noise(float(i) / 5.0, float(k) / 7.0, c.seed_v + 13) - 0.5) * 1.1 < 0.62 and c.vol.get_voxel(i, c.gy, k) == 0:
				c.vol.fill_column(i, k, 1, (land[i + k * c.sx] if open and land.size() == c.sx * c.sz else c.gy) - 1, c.shade("path", i / 5, k / 5))


## A flat spread with uneven edges, a voxel thick: trodden ground, mud, ash.
static func patch(c: PoiCanvas, r: String, x: float, z: float, rx: float, rz: float) -> void:
	for k in range(c.vk(z - rz), c.vk(z + rz) + 1):
		for i in range(c.vi(x - rx), c.vi(x + rx) + 1):
			var p := c.at_m(i, c.gy, k)
			var d := Vector2((p.x - x) / rx, (p.z - z) / rz).length()
			if d + (VoxelVolume.value_noise(float(i) / 6.0, float(k) / 6.0, c.seed_v + 13) - 0.5) * 0.5 < 0.9:
				var y := c.ground_at(i, k)
				if c.vol.get_voxel(i, y, k) == 0 and (y == c.gy or c.vol.get_voxel(i, y - 1, k) != 0):
					c.fill(r, i, y, k, i, y, k)


## A rope between two points (metres), sagging by `sag` m in the middle.
static func rope(c: PoiCanvas, a: Vector3, b: Vector3, sag := 0.4, r := "rope") -> void:
	var n := maxi(int(a.distance_to(b) * 1.5), 3)
	var id_v := c.shade(r, int(a.x * 5.0), int(b.z * 5.0))
	var prev := a
	for q in range(1, n + 1):
		var t := float(q) / float(n)
		var p := a.lerp(b, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0)
		line(c, id_v, prev, p, r)
		prev = p


## A line of single voxels, each joined to the next by a face.
static func line(c: PoiCanvas, id_v: int, a: Vector3, b: Vector3, r := "") -> void:
	var g := vox(c, a)
	var e := vox(c, b)
	var p := Vector3i(int(floorf(g.x)), int(floorf(g.y)), int(floorf(g.z)))
	var q := Vector3i(int(floorf(e.x)), int(floorf(e.y)), int(floorf(e.z)))
	var n := maxi(int((e - g).length() * 1.5), 1)
	c.fill_id(id_v, p.x, p.y, p.z, p.x, p.y, p.z)
	for s in range(1, n + 1):
		var m := g.lerp(e, float(s) / float(n))
		var t := Vector3i(int(floorf(m.x)), int(floorf(m.y)), int(floorf(m.z)))
		if s == n:
			t = q
		for ax in 3:
			while p[ax] != t[ax]:
				p[ax] += signi(t[ax] - p[ax])
				c.fill_id(id_v, p.x, p.y, p.z, p.x, p.y, p.z)
	PoiGem.beam(c, r, id_v, g, e, 1)


## Cloth hung along a line and torn at its foot: from a to b (metres), `drop` m deep, blown along `lean` (m per m).
static func rag(c: PoiCanvas, r: String, a: Vector3, b: Vector3, drop: float, torn := 0.5, lean := Vector3.ZERO) -> void:
	var n := maxi(int(a.distance_to(b) * INV * 1.5), 1)
	for q in n + 1:
		var t := float(q) / float(n)
		var noise := VoxelVolume.value_noise(float(q) / 6.0, a.x * 3.0 + a.y, c.seed_v + 21)
		var d := drop * (1.0 - torn * noise) * (0.6 if torn > 0.3 and c.h(q / 5, 3, int(a.z * 4.0)) < torn * 0.35 else 1.0)
		var m := maxi(int(d * INV * 1.3), 1)
		var top := a.lerp(b, t)
		var id_v := c.shade(r, q / 9, int(a.y * 4.0), 4)
		var prev := top
		for s in range(1, m + 1):
			var y := d * float(s) / float(m)
			var p := top - Vector3(0.0, y, 0.0) + lean * y * (0.6 + 0.4 * sin(t * 9.0 + y))
			line(c, id_v, prev, p)
			prev = p


## A skeleton or a body where a man fell (docs/STYLE_RULES.md: the measure of blood is the player's). `dir` where the
## head lies. gore off: his cloak and boots; low: bones in rags or a shroud; full: the man.
static func fallen(c: PoiCanvas, x: float, z: float, dir: float, y := 0.0, cloth := "cloth") -> void:
	var f := Frame.new(c, Vector3(x, y, z), Basis(Vector3.UP, dir))
	match c.gore:
		"off":
			f.box(cloth, Vector3(-0.3, 0.0, -0.6), Vector3(0.3, 0.12, 0.35))
			f.box("hide", Vector3(-0.2, 0.0, -0.95), Vector3(0.2, 0.2, -0.75))
		"full":
			f.box(cloth, Vector3(-0.25, 0.0, -0.1), Vector3(0.25, 0.3, 0.55))
			f.box("hide", Vector3(-0.25, 0.0, -0.95), Vector3(-0.03, 0.2, -0.1))
			f.box("hide", Vector3(0.05, 0.0, -0.9), Vector3(0.27, 0.2, -0.1))
			f.box("flesh", Vector3(-0.12, 0.0, 0.55), Vector3(0.12, 0.25, 0.82))
			f.box("flesh", Vector3(0.25, 0.0, 0.2), Vector3(0.75, 0.12, 0.35))
			f.box("blood", Vector3(-0.5, 0.0, 0.1), Vector3(-0.2, 0.05, 0.7))
		_:
			f.box("bone", Vector3(-0.06, 0.0, -0.1), Vector3(0.06, 0.12, 0.6))
			for q in 3:
				f.box("bone", Vector3(-0.24, 0.0, 0.1 + 0.25 * float(q)), Vector3(0.24, 0.22, 0.2 + 0.25 * float(q)))
			f.box(cloth, Vector3(-0.26, 0.0, -0.3), Vector3(0.26, 0.2, 0.14))
			f.box("bone", Vector3(-0.2, 0.0, -0.95), Vector3(-0.08, 0.12, -0.3))
			f.box("bone", Vector3(0.08, 0.0, -0.9), Vector3(0.2, 0.12, -0.3))
			f.box("bone", Vector3(-0.12, 0.0, 0.6), Vector3(0.12, 0.25, 0.85))


## A strongbox; its lid thrown back and nothing in it when somebody was here before.
static func chest(f: Frame, p: Vector3, robbed: bool, hook := "") -> void:
	f.boards("plank", p + Vector3(-0.45, 0.0, -0.3), p + Vector3(0.45, 0.5, 0.3), 1, 0.25)
	for s: float in [-0.45, 0.33]:
		f.box(METAL, p + Vector3(s, 0.0, -0.32), p + Vector3(s + 0.12, 0.52, 0.32))
	if robbed:
		f.box("dark", p + Vector3(-0.32, 0.4, -0.18), p + Vector3(0.32, 0.52, 0.18))
		f.box("plank", p + Vector3(-0.45, 0.4, -0.42), p + Vector3(0.45, 0.95, -0.3))
	else:
		f.box("plank", p + Vector3(-0.45, 0.5, -0.3), p + Vector3(0.45, 0.64, 0.3))
		f.box(GILT, p + Vector3(-0.08, 0.36, 0.3), p + Vector3(0.08, 0.52, 0.42))
	if hook != "":
		f.c.hook(hook, f.w(p + Vector3(0.0, 0.0, 0.95)))


## A barrel standing or on its side.
static func barrel(f: Frame, p: Vector3, lying := false) -> void:
	var c := f.c
	if PoiFine.on(c):
		PoiFine.put(c, "barrel", f.w(p + (Vector3(0.0, 0.29, -0.43) if lying else Vector3.ZERO)), f.b * (Basis(Vector3.RIGHT, PI * 0.5) if lying else Basis(Vector3.UP, c.h(int(p.x * 9.0), int(p.z * 9.0), 64) * TAU)))
		return
	var g := vox(c, f.w(p))
	var i := int(floorf(g.x))
	var y := int(roundf(g.y))
	var k := int(floorf(g.z))
	if lying:
		for q in range(-3, 4):
			var rr := 2.6 if absi(q) < 3 else 2.2
			for dy in range(-2, 3):
				var w := int(sqrt(maxf(rr * rr - float(dy * dy), 0.0)))
				c.fill(METAL if absi(q) == 2 else "plank", i - w, y + 2 + dy, k + q, i + w, y + 2 + dy, k + q)
		return
	c.disc("plank", i, k, 2.5, y, y + 6, 7)
	c.ring(METAL, i, k, 2.6, 1.8, y + 1, y + 1)
	c.ring(METAL, i, k, 2.6, 1.8, y + 5, y + 5)


static func crate(f: Frame, p: Vector3, s := 0.6, r := "plank") -> void:
	f.boards(r, p + Vector3(-s * 0.5, 0.0, -s * 0.5), p + Vector3(s * 0.5, s, s * 0.5), 1, 0.25)
	f.box("timber", p + Vector3(-s * 0.5 - 0.02, 0.0, -s * 0.5 - 0.02), p + Vector3(-s * 0.5 + 0.1, s, -s * 0.5 + 0.1))
	f.box("timber", p + Vector3(s * 0.5 - 0.1, 0.0, s * 0.5 - 0.1), p + Vector3(s * 0.5 + 0.02, s, s * 0.5 + 0.02))


## A book or a paper on a board: shut under dust, or left open with a candle by it by whoever read it.
static func book(f: Frame, p: Vector3, read: bool) -> void:
	if not read:
		f.box("hide", p + Vector3(-0.13, 0.0, -0.18), p + Vector3(0.13, 0.12, 0.18))
		return
	f.box("canvas", p + Vector3(-0.3, 0.0, -0.2), p + Vector3(0.3, 0.1, 0.2))
	f.box("dark", p + Vector3(-0.02, 0.1, -0.2), p + Vector3(0.02, 0.12, 0.2))
	f.box("lamp", p + Vector3(0.38, 0.0, -0.18), p + Vector3(0.48, 0.3, -0.08))
	glow(f.c, "lamp", f.w(p + Vector3(0.43, 0.45, -0.13)), 0.6, 3.5)


## A strip of his own cloth, tied where somebody stood to look out.
static func pennant(c: PoiCanvas, p: Vector3) -> void:
	rag(c, "cloth", p, p + Vector3(1.1, 0.12, 0.0), 0.4, 0.5)


## A lantern hanging from `p` (metres): iron cage, a light where somebody keeps it.
static func lantern(c: PoiCanvas, p: Vector3, lit: bool, rng := 8.0, energy := 1.4) -> void:
	var g := vox(c, p)
	var i := int(floorf(g.x))
	var y := int(floorf(g.y))
	var k := int(floorf(g.z))
	c.fill(METAL, i, y - 1, k, i, y, k)
	c.fill(METAL, i - 1, y - 2, k - 1, i + 1, y - 2, k + 1)
	c.fill("lamp" if lit else "dark", i - 1, y - 4, k - 1, i + 1, y - 3, k + 1)
	c.fill(METAL, i - 1, y - 5, k - 1, i + 1, y - 5, k + 1)
	if lit:
		c.lamp_light("lamp", c.at_m(i, y - 4, k), energy, rng)


## A second canvas over the same ground for what is seen and bars nobody: rigging, rags, reeds, stakes, small litter. It
## is drawn along with the body and becomes a still part without walls (`dress_part`, `dress_draw`), so that what one
## walks on stays plain for the feet. It shares the body's free places, lamps and hooks.
static func dress(c: PoiCanvas, spec: Dictionary) -> PoiCanvas:
	# (The canvas may be wider than the body: its bank lies round it.)
	var wide := Vector2(float(c.sx - PoiCanvas.BORDER * 2 - 8), float(c.sz - PoiCanvas.BORDER * 2 - 8)) * S * 0.5
	var e := PoiCanvas.new(c.style, wide, float(c.sy - 4 - c.gy) * S, float(c.gy) * S, c.seed_v, c.state, c.gore)
	e._salt = 7000
	PoiGem.open(e)
	c.set_meta(&"land", c.stand.duplicate())
	e.half = c.half
	e.stand = c.stand
	e.taken = c.taken
	e.lights = c.lights
	e.flames = c.flames
	e.hooks = c.hooks
	spec["_dress"] = e
	return e


## Light of a role's own colour (lamp, ember, cold): the palette is the theme's, no colour stands here.
static func glow(c: PoiCanvas, r: String, p: Vector3, energy := 1.0, rng := 6.0) -> void:
	if r in ["lamp", "ember", "glow", "crystal"]:
		c.lamp_light(r, p, energy, rng)
	else:
		c.light(p, c.pal.color_of(c.ids(r)[0]), energy, rng)


## What the wind moves: a part with its pivot at `at` (metres), drawn by `strokes(canvas)` round that pivot, turning about
## `axis`. half, over and under: its canvas. It bars nobody.
static func sway(spec: Dictionary, id: String, at: Vector3, axis: Vector3, half: Vector2, over: float, under: float, amp: float, rate: float, strokes: Callable) -> void:
	if not spec.has("_moves"):
		spec["_moves"] = []
	(spec["_moves"] as Array).append({"id": id, "at": at, "axis": axis, "motion": "sway", "rate": rate, "amp": amp, "half": half, "height": over, "footing": under, "solid": false, "strokes": strokes})


## Everything of a body that is a part: its dress, what sways. (`draw` has told the spec what there is.)
static func parts_of(spec: Dictionary) -> Array:
	var out := dress_part(spec)
	for m: Dictionary in spec.get("_moves", []):
		var p := m.duplicate()
		p.erase("strokes")
		out.append(p)
	return out


static func part_draw(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	if id == "dress":
		dress_draw(c, spec)
		return
	for m: Dictionary in spec.get("_moves", []):
		if String(m["id"]) == id and m.has("strokes"):
			(m["strokes"] as Callable).call(c)


## On open ground (a shore, a shallow) what stands at its floor's level goes on down to the land or the bed by itself: a hull
## does not end at the water's face, nor a rock.
static func _down_to_land(c: PoiCanvas) -> void:
	var land: PackedInt32Array = c.get_meta(&"land", PackedInt32Array())
	if land.size() != c.sx * c.sz:
		return
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var l := land[i + k * c.sx]
			if l >= c.gy:
				continue
			var y := c.gy if c.vol.get_voxel(i, c.gy, k) != 0 else c.gy - 1
			var v := c.vol.get_voxel(i, y, k)
			if v == 0:
				continue
			while y > 1 and c.vol.get_voxel(i, y - 1, k) != 0:
				y -= 1
			var to := maxi(l - 4, 1)
			if y > to:
				c.vol.fill_column(i, k, to, y - 1, v)


## The last thing a body does: what of it holds by nothing falls, first of the body, then of its dress - a shroud whose mast
## is gone, a plank that hung on a rib. Dress is carried by the body, by the ground, and where the place has water (its
## script's WATER) by that. `gone`: how far the land's weather has it.
static func settle(c: PoiCanvas, e: PoiCanvas, gone: float, water := {}, weathered := true) -> void:
	if weathered:
		weather(c, gone)
		weather(e, gone)
	PoiFine.stand_in(c)                                          # a board on two casks lies on something
	PoiFine.stand_in(e)
	_down_to_land(c)
	c.sweep_floaters()
	var a := c.vol.get_data()
	var b := e.vol.get_data()
	var lay := c.sx * c.sz
	var n := b.size()
	var kept := PackedByteArray()
	kept.resize(n)
	var q := PackedInt32Array()
	var dry := -1.0e9 if water.is_empty() else float(water["edge"]) - 0.5
	var face := 0 if water.is_empty() else c.vy(float(water["level"]))
	for y in range(1, c.sy - 1):
		var at := y * lay
		if b.slice(at, at + lay).count(0) == lay:
			continue
		for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
			var row := at + k * c.sx
			if b.slice(row, row + c.sx).count(0) == c.sx:
				continue
			var low := y <= (c.gy if (float(k - c.cz) + 0.5) * S > dry else face)
			for i in range(row + PoiCanvas.BORDER, row + c.sx - PoiCanvas.BORDER):
				if b[i] != 0 and (low or a[i] != 0 or a[i - 1] != 0 or a[i + 1] != 0 or a[i - c.sx] != 0 or a[i + c.sx] != 0 or a[i - lay] != 0 or a[i + lay] != 0):
					kept[i] = b[i]
					q.append(i)
	var head := 0
	while head < q.size():
		var p := q[head]
		head += 1
		for d: int in [1, -1, c.sx, -c.sx, lay, -lay]:
			var o := p + d
			if o >= 0 and o < n and b[o] != 0 and kept[o] == 0:
				kept[o] = b[o]
				q.append(o)
	e.vol.set_data(kept)


## The row of `parts` for it: none where `draw` has not run on this spec.
static func dress_part(spec: Dictionary) -> Array:
	var e: PoiCanvas = spec.get("_dress")
	if e == null:
		return []
	return [{"id": "dress", "at": Vector3.ZERO, "axis": Vector3.UP, "motion": "still", "half": Vector2(float(e.sx - PoiCanvas.BORDER * 2 - 8), float(e.sz - PoiCanvas.BORDER * 2 - 8)) * S * 0.5, "height": float(e.sy - 4 - e.gy) * S, "footing": float(e.gy) * S, "solid": false}]


static func dress_draw(c: PoiCanvas, spec: Dictionary) -> void:
	var e: PoiCanvas = spec.get("_dress")
	spec.erase("_dress")
	if bool(spec.get("keep_canvas", false)):                      # the tests look into it
		spec["dress_canvas"] = e
	if e != null and e.vol.get_data().size() == c.vol.get_data().size():
		c.vol.set_data(e.vol.get_data())
		if e.has_meta(PoiGem.META):
			c.set_meta(PoiGem.META, e.get_meta(PoiGem.META))      # its ropes and spars were told on the first canvas
		if e.has_meta(PoiRound.META):
			c.set_meta(PoiRound.META, e.get_meta(PoiRound.META))


## The land's weather on what stands here, in whole patches rather than specks: moss on stone and old wood by the land's
## damp and the place's wear. (Snow is not of the voxels: the overworld's material lays it on every body.)
static func weather(c: PoiCanvas, gone: float) -> void:
	var moss := float(c.traits.get("moss", 0.3)) * clampf(gone * 1.25, 0.1, 1.0)
	if moss > 0.05:
		var ids_m := c.ids("moss")
		for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
			for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
				if VoxelVolume.value_noise(float(i) / 9.0, float(k) / 9.0, c.seed_v + 5) < 1.0 - moss * 0.62:
					continue
				var t := c.vol.get_column_top(i, k)
				if t < c.gy or t >= c.sy - 3:
					continue
				c.vol.set_voxel(i, t, k, ids_m[(i / 7 + k / 9) % ids_m.size()])


## Fire has gone over it: what was wood, reed and cloth is char, more towards the top and by patches.
static func scorch(c: PoiCanvas, amount: float) -> void:
	var burns := PackedByteArray()
	burns.resize(256)
	for r: String in ["timber", "plank", "roof", "cloth", "canvas", "hide", "logwall", "door", "rope", "straw", "deadwood", "bark"]:
		for v: int in c.ids(r):
			burns[v] = 1
	var cid := c.ids("char")
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	for y in range(c.gy, c.sy - 1):
		var lift := float(y - c.gy) / 60.0
		var at := y * lay
		for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
			var row := at + k * c.sx
			for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
				var v := data[row + i]
				if v == 0 or burns[v] == 0:
					continue
				if VoxelVolume.value_noise(float(i) / 9.0 + float(y) / 7.0, float(k) / 9.0, c.seed_v + 61) < amount + lift * 0.3:
					data[row + i] = cid[(i + y + k) % cid.size()]
	c.vol.set_data(data)
	role(c, "char", ["char"])
