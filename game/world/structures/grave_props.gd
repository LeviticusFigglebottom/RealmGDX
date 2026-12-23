extends RefCounted
## What stands on the burial plain (region_necropolis.gd), as fine meshes of cut and weathered stone. All of them stand in the
## ground: y 0 is the ground line, their foot goes below it. VoxelCraft.build_prop asks here for a kind it does not know.
##   grave_0 .. grave_7     a stele, its face to +z, leaning as the years left it; 6 broken off, 7 fallen on its back
##   stela_great            the great stela at the end of the way, 8.6 m, on three steps, its face to +z
##   menhir_0 .. menhir_2   a standing stone, 4 to 6 m, unhewn
##   mound_0 .. mound_2   a turfed mound 5, 6.5 and 8.5 m in radius with a kerb of stones and a shut door of slabs to +z
##   tomb_0, tomb_1         a broken mausoleum 5 m wide and 6.4 deep, its door to +z

const FineMesh := preload("res://world/nature/fine_mesh.gd")
const KINDS := ["grave_0", "grave_1", "grave_2", "grave_3", "grave_4", "grave_5", "grave_6", "grave_7", "stela_great", "menhir_0", "menhir_1", "menhir_2",
	"mound_0", "mound_1", "mound_2", "tomb_0", "tomb_1"]
const BARROW_R: Array[float] = [5.0, 6.5, 8.5]
static var COLS: Dictionary = (ThemeData.load_json("structures/graves.json") as Dictionary)["colours"]
## A grave's outline on its face, right half from the foot up, in metres (y from the ground), then lean fore and aft and sidewise, thickness.
const STELES := [
	{"o": [[0.30, -0.4], [0.32, 0.72], [0.27, 0.9], [0.16, 1.02], [0.0, 1.06]], "lean": [4.0, 3.0], "t": 0.15},
	{"o": [[0.26, -0.4], [0.27, 0.95], [0.17, 1.0], [0.17, 1.1], [0.0, 1.22]], "lean": [-6.0, 2.0], "t": 0.13},
	{"o": [[0.34, -0.4], [0.36, 0.55], [0.3, 0.74], [0.0, 0.8]], "lean": [9.0, -4.0], "t": 0.18},
	{"o": [[0.2, -0.4], [0.19, 0.78], [0.33, 0.86], [0.36, 1.04], [0.3, 1.24], [0.14, 1.36], [0.0, 1.38]], "lean": [3.0, -7.0], "t": 0.16},
	{"o": [[0.3, -0.4], [0.27, 1.12], [0.0, 1.42]], "lean": [-3.0, -3.0], "t": 0.17},
	{"o": [[0.36, -0.4], [0.36, 0.42], [0.22, 0.56], [0.0, 0.58]], "lean": [-10.0, 5.0], "t": 0.2},
	{"o": [[0.31, -0.4], [0.32, 0.5], [0.12, 0.38], [0.0, 0.55]], "lean": [5.0, 8.0], "t": 0.15},
	{"o": [[0.3, -0.4], [0.32, 0.72], [0.27, 0.9], [0.0, 1.0]], "lean": [0.0, 0.0], "t": 0.16},
]


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func build(_craft: RefCounted, kind: String, sd: int) -> Dictionary:
	var m := FineMesh.new()
	m.sd = 40 + KINDS.find(kind) + sd * 0
	m.set_groups(COLS)
	var n := int(kind.get_slice("_", 1)) if kind != "stela_great" else 0
	var size := Vector3.ONE
	match kind.get_slice("_", 0):
		"grave":
			_grave(m, n)
			size = Vector3(0.8, 1.3, 0.5) if n != 7 else Vector3(0.8, 0.3, 1.6)
		"stela":
			_stela(m)
			size = Vector3(4.4, 8.6, 4.0)
		"menhir":
			size = Vector3(2.0, [4.2, 5.2, 6.1][n], 1.6)
			_menhir(m, size.y, n)
		"mound":
			_mound(m, BARROW_R[n], n)
			size = Vector3(BARROW_R[n] * 2.0, BARROW_R[n] * 0.36, BARROW_R[n] * 2.0)
		"tomb":
			_tomb(m, n)
			size = Vector3(5.4, 4.6, 6.8)
	var arr: Array = m.result()["arrays"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col := PackedVector3Array()
	for k: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		col.append(v[k])
	return {"mesh": mesh, "col": col, "size": size, "lights": [], "hooks": [], "flames": []}


## A block with struck edges (HarbourProps' boulder, less rough): centre, half size, turned.
static func _block(m: FineMesh, ce: Vector3, half: Vector3, turn: Basis, role: String, h: float) -> void:
	HarbourProps._boulder(m, ce, half, turn, role, h * 0.25)


## A slab cut to `outline` (its right half from the foot up, mirrored), `t` thick, its arris struck off, moved by `at`.
static func _slab(m: FineMesh, outline: Array, t: float, at: Transform3D, h: float) -> void:
	var ring := PackedVector2Array()
	for p: Array in outline:
		ring.append(Vector2(p[0], p[1]))
	for k in range(outline.size() - 1, -1, -1):
		if float(outline[k][0]) > 0.001:
			ring.append(Vector2(-float(outline[k][0]), outline[k][1]))
	var c := Vector2.ZERO
	for p2 in ring:
		c += p2 / float(ring.size())
	var bev := minf(0.035 + t * 0.06, t * 0.4)
	var loops: Array = [[t * 0.5, bev], [t * 0.5 - bev, 0.0], [-t * 0.5 + bev, 0.0], [-t * 0.5, bev]]       # [z, how far drawn in]
	var pt := func(i: int, l: int) -> Vector3:
		var q := ring[i % ring.size()]
		q -= (q - c).normalized() * float(loops[l][1])
		return at * Vector3(q.x, q.y, loops[l][0])
	for i2 in ring.size():
		var out2 := (ring[i2] + ring[(i2 + 1) % ring.size()]) * 0.5 - c
		for l2 in 3:
			var nz := [0.8, 0.0, -0.8][l2] as float
			var high := clampf((ring[i2].y - 0.2) / 1.2, 0.0, 1.0)
			HarbourProps._quad(m, pt.call(i2, l2), pt.call(i2 + 1, l2), pt.call(i2 + 1, l2 + 1), pt.call(i2, l2 + 1), at.basis * Vector3(out2.x, out2.y, nz).normalized(),
				m.col("lichen" if high > 0.6 and h > 0.55 and l2 == 1 else "stone", h, 0.9 + 0.14 * high), false, FineMesh.STONE)
		for face: int in [0, 3]:
			var ctr: Vector3 = at * Vector3(c.x, c.y, loops[face][0])
			var a: Vector3 = pt.call(i2, face)
			var b: Vector3 = pt.call(i2 + 1, face)
			var nrm := (at.basis * Vector3(0, 0, 1.0 if face == 0 else -1.0)).normalized()
			var cc: Color = m.col("stone", h, 0.98)
			m.tri(ctr, a, b, nrm, cc, cc, cc, Vector3.ZERO, FineMesh.STONE, Vector2(ctr.x, ctr.z))


## A sunk line or panel on a slab's face: dark, a hair before the face.
static func _cut(m: FineMesh, x0: float, y0: float, x1: float, y1: float, z: float, at: Transform3D) -> void:
	var cc: Color = m.col("cut", 0.3)
	HarbourProps._quad(m, at * Vector3(x0, y0, z), at * Vector3(x1, y0, z), at * Vector3(x1, y1, z), at * Vector3(x0, y1, z), at.basis.z, cc, false, FineMesh.STONE)


static func _grave(m: FineMesh, n: int) -> void:
	var s: Dictionary = STELES[n]
	m.stream(n)
	var b: Basis = Basis.from_euler(Vector3(deg_to_rad(float(s["lean"][0])), deg_to_rad(m.rr(-5.0, 5.0)), deg_to_rad(float(s["lean"][1]))))
	var at := Transform3D(b, Vector3.ZERO)
	if n == 7:
		at = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-84.0), deg_to_rad(7.0), deg_to_rad(3.0))), Vector3(0.0, 0.05, 0.45))
	_slab(m, s["o"], s["t"], at, float(n % 4) / 4.0 + 0.1)
	var z := float(s["t"]) * 0.5 + 0.004
	if n in [0, 1, 4]:                              # three lines of writing nobody reads any more
		for k in 3:
			_cut(m, -0.17 + 0.02 * k, 0.62 - 0.13 * k, 0.16 - 0.03 * k, 0.65 - 0.13 * k, z, at)
	elif n == 3:                                    # a wheel head: four hollows
		for q: Vector2 in [Vector2(-0.14, 0.98), Vector2(0.14, 0.98), Vector2(-0.12, 1.2), Vector2(0.12, 1.2)]:
			_cut(m, q.x - 0.055, q.y - 0.055, q.x + 0.055, q.y + 0.055, z, at)
	elif n == 2 or n == 7:
		_cut(m, -0.12, 0.3, 0.12, 0.56, z, at)
	if n == 6:                                      # what broke off lies before it
		_block(m, Vector3(0.18, 0.05, 0.42), Vector3(0.27, 0.09, 0.2), Basis.from_euler(Vector3(0.1, 0.5, 0.12)), "stone", 0.4)


static func _stela(m: FineMesh) -> void:
	for k in 3:                                     # three steps of slabs, sunk and shifted
		var half := 2.2 - 0.55 * float(k)
		for sx: float in [-0.5, 0.5]:
			for sz: float in [-0.5, 0.5]:
				m.stream(k * 4 + int(sx + 1.0) + 2 * int(sz + 1.0))
				var y: float = -0.12 + 0.26 * float(k) + m.rr(-0.035, 0.02)
				_block(m, Vector3(sx * half, y, sz * half * 0.9), Vector3(half * 0.495, 0.26, half * 0.445), Basis.from_euler(Vector3(m.rr(-0.02, 0.02), 0, m.rr(-0.02, 0.02))), "stone" if k > 0 else "dark", m.r())
	var at := Transform3D(Basis.from_euler(Vector3(deg_to_rad(1.6), 0, deg_to_rad(-1.2))), Vector3(0, 0.5, 0))
	_slab(m, [[0.86, -0.4], [0.84, 2.6], [0.8, 5.2], [0.74, 6.9], [0.95, 7.0], [0.95, 7.3], [0.55, 7.75], [0.0, 8.1]], 0.62, at, 0.15)
	var z := 0.315
	_cut(m, -0.6, 1.0, -0.54, 6.5, z, at)
	_cut(m, 0.54, 1.0, 0.6, 6.5, z, at)
	for k2 in 9:                                    # rows of signs between two upright lines
		var y2 := 1.3 + 0.44 * float(k2)
		for q in 4:
			m.stream(100 + k2 * 4 + q)
			if m.r() < 0.16:
				continue                            # weathered away
			var x := -0.36 + 0.24 * float(q)
			_cut(m, x - 0.07, y2, x + m.rr(0.0, 0.07), y2 + m.rr(0.05, 0.2), z, at)
	for a in 12:                                    # a sun with rays over them
		var dv := Vector2.from_angle(TAU * float(a) / 12.0)
		var c := Vector2(0, 5.95)
		var s := Vector2(-dv.y, dv.x) * 0.035
		var cc: Color = m.col("cut", 0.3)
		var p := func(v: Vector2) -> Vector3: return at * Vector3(v.x, v.y, z)
		HarbourProps._quad(m, p.call(c + dv * 0.2 - s), p.call(c + dv * 0.42 - s * 0.4), p.call(c + dv * 0.42 + s * 0.4), p.call(c + dv * 0.2 + s), at.basis.z, cc, false, FineMesh.STONE)


## An unhewn stone: rings of an uneven five-sided section, drawing in and turning a little to the top.
static func _menhir(m: FineMesh, high: float, n: int) -> void:
	var rings := 7
	var sides := 6
	var pts: Array = []
	for j in rings + 1:
		var t := float(j) / float(rings)
		var y := lerpf(-0.6, high, t)
		var wide := lerpf(0.98, 0.5, pow(t, 1.3)) * (1.0 if j < rings else 0.55)
		var off := Vector2(0.24 * sin(t * 2.2 + n), 0.1 * t * t)
		var ring := PackedVector3Array()
		for i in sides:
			m.stream(n * 200 + j * sides + i)
			var a: float = TAU * float(i) / float(sides) + 0.16 * t + m.rr(-0.1, 0.1)
			var r: float = wide * m.rr(0.86, 1.1)
			ring.append(Vector3(cos(a) * r + off.x, y + (m.rr(-0.16, 0.16) if j > 0 else 0.0), sin(a) * r * 0.66 + off.y))
		pts.append(ring)
	for j2 in rings:
		for i2 in sides:
			var a2: Vector3 = pts[j2][i2]
			var b2: Vector3 = pts[j2][(i2 + 1) % sides]
			var c2: Vector3 = pts[j2 + 1][(i2 + 1) % sides]
			var d2: Vector3 = pts[j2 + 1][i2]
			m.stream(9000 + n * 200 + j2 * sides + i2)
			var h: float = m.r()
			var out := (a2 + b2) * 0.5
			HarbourProps._quad(m, a2, b2, c2, d2, Vector3(out.x, 0.1, out.z), m.col("lichen" if h > 0.9 and j2 > 2 else "stone", 0.45 * h, 0.86 + 0.16 * float(j2) / rings), false, FineMesh.STONE)
	var top := Vector3.ZERO
	for q: Vector3 in pts[rings]:
		top += q / float(sides)
	top.y += 0.14
	for i3 in sides:
		var cc: Color = m.col("stone", 0.6, 1.04)
		m.tri(top, pts[rings][i3], pts[rings][(i3 + 1) % sides], Vector3.UP, cc, cc, cc, Vector3.ZERO, FineMesh.STONE, Vector2(top.x, top.z))


static func _mound(m: FineMesh, r: float, n: int) -> void:
	var high := r * 0.35
	var rings := 9
	var sides := 28
	var at := func(j: int, i: int) -> Vector3:
		var t := float(j) / float(rings)                    # 0 the rim, 1 the crown
		var a := TAU * float(i % sides) / float(sides)
		var rr := r * cos(t * PI * 0.5) if j < rings else 0.0
		m.stream(n * 1000 + j * sides + i % sides)
		var y: float = -0.5 + (high + 0.5) * pow(sin(t * PI * 0.5), 0.85) + (m.rr(-0.06, 0.06) if j > 0 and j < rings else 0.0)
		if t > 0.75:                                        # it has sunk in at the crown
			y -= 0.16 * (t - 0.75) / 0.25
		return Vector3(cos(a) * rr, y, sin(a) * rr)
	for j2 in rings:
		for i2 in sides:
			var a2: Vector3 = at.call(j2, i2)
			var b2: Vector3 = at.call(j2, i2 + 1)
			var c2: Vector3 = at.call(j2 + 1, i2 + 1)
			var d2: Vector3 = at.call(j2 + 1, i2)
			m.stream(5000 + n * 1000 + j2 * 9 + i2 / 2)
			var mid := (a2 + c2) * 0.5                       # patches of longer and shorter grass, not a face each
			var patch := 0.5 + 0.28 * sin(mid.x * 0.9 + n * 2.0 + 1.3 * sin(mid.z * 0.5)) + 0.22 * sin(mid.z * 1.15 - n + 1.1 * sin(mid.x * 0.62))
			var turf0: Color = m.col("turf", 0.0)
			var cc := turf0.lerp(m.col("turf", 0.99), patch) * (0.95 + 0.012 * j2 + m.rr(-0.02, 0.02))
			cc.a = 1.0
			var nrm := Vector3((a2.x + b2.x) * 0.5 / r, 0.9, (a2.z + b2.z) * 0.5 / r).normalized()
			if j2 < rings - 1:
				HarbourProps._quad(m, a2, b2, c2, d2, nrm, cc, false, FineMesh.STONE)
			else:
				m.tri(a2, b2, c2, nrm, cc, cc, cc, Vector3.ZERO, FineMesh.STONE, Vector2(a2.x, a2.z))
	var many := int(TAU * r / 1.35)                         # the kerb, some of it gone
	for k in many:
		m.stream(7000 + n * 100 + k)
		var a3 := TAU * float(k) / float(many)
		if m.r() < 0.22 or absf(angle_difference(a3, PI * 0.5)) < 1.6 / r:
			continue
		_block(m, Vector3(cos(a3) * (r - 0.1), 0.02, sin(a3) * (r - 0.1)), Vector3(m.rr(0.42, 0.6), m.rr(0.32, 0.55), m.rr(0.22, 0.34)),
			Basis.from_euler(Vector3(m.rr(-0.12, 0.12), PI * 0.5 - a3, m.rr(-0.1, 0.1))), "stone", m.r())
	# the door: two uprights, a lintel, the slab that shuts it
	var z := r - 0.35
	for sx: float in [-1.0, 1.0]:
		_block(m, Vector3(sx * 0.85, 0.45, z), Vector3(0.3, 1.05, 0.42), Basis.from_euler(Vector3(0.03 * sx, 0.0, -0.04 * sx)), "stone", 0.3 + 0.2 * sx)
	_block(m, Vector3(0.0, 1.62, z), Vector3(1.4, 0.24, 0.5), Basis.from_euler(Vector3(0, 0, 0.035)), "stone", 0.7)
	_block(m, Vector3(0.0, 0.4, z - 0.12), Vector3(0.58, 1.0, 0.16), Basis.IDENTITY, "dark", 0.4)
	for sx2: float in [-1.0, 1.0]:                          # the mound drawn forward over their flanks
		_block(m, Vector3(sx2 * 1.55, 0.2, z - 0.35), Vector3(0.6, 0.75, 0.7), Basis.from_euler(Vector3(0.0, 0.3 * sx2, 0.12 * sx2)), "turf", 0.4)


## Courses of cut stone up to a broken line, a stepped plinth, a porch of two pillars, the roof fallen in.
static func _tomb(m: FineMesh, n: int) -> void:
	var hw := 2.3
	var hd := 2.9
	for k in 2:
		var g := 0.42 - 0.42 * float(k)
		for i in 5:
			for side in 4:
				m.stream(n * 5000 + k * 40 + i * 4 + side)
				var along := side < 2
				var full: float = (hw + g) if along else (hd + g)
				var u := (float(i) + 0.5) / 5.0 * 2.0 - 1.0
				var p := Vector3(u * full, -0.18 + 0.3 * k, (hd + g - 0.3) * (1.0 if side == 0 else -1.0)) if along else Vector3((hw + g - 0.3) * (1.0 if side == 2 else -1.0), -0.18 + 0.3 * k, u * full)
				_block(m, p, Vector3(full / 5.0 * 0.985, 0.3, 0.3) if along else Vector3(0.3, 0.3, full / 5.0 * 0.985), Basis.from_euler(Vector3(0, m.rr(-0.02, 0.02), m.rr(-0.02, 0.02))), "stone", m.r())
	HarbourProps._beam_box(m, Vector3(-hw + 0.1, -0.2, -hd + 0.1), Vector3(hw - 0.1, 0.36, hd - 0.1), m.col("dark", 0.4, 0.8))
	var broken := func(a: float) -> float:                  # how high the wall still stands, round the house
		return 2.55 + 1.05 * sin(a * (1.0 + n) + 0.7 + 2.1 * n) + 0.45 * sin(a * 3.0 + n)
	for course in 8:
		var y := 0.6 + 0.44 * float(course)
		for wall in 4:
			var along2 := wall < 2
			var half := hw if along2 else hd
			var cnt := 5 if along2 else 6
			for i2 in cnt + (course % 2):
				m.stream(n * 5000 + 1000 + course * 64 + wall * 8 + i2)
				var u2 := (float(i2) + (0.0 if course % 2 == 1 else 0.5)) / float(cnt) * 2.0 - 1.0
				var bh := half / float(cnt) * 0.985
				if course % 2 == 1 and (i2 == 0 or i2 == cnt):
					bh *= 0.5
					u2 += (0.5 if i2 == 0 else -0.5) / float(cnt)
				var c := Vector3(u2 * half, y, (hd - 0.22) * (1.0 if wall == 0 else -1.0)) if along2 else Vector3((hw - 0.22) * (1.0 if wall == 2 else -1.0), y, u2 * (hd - 0.44))
				if wall == 0 and absf(c.x) < 0.95 and y < 2.6:
					continue                                  # the door
				if y > float(broken.call(atan2(c.x, c.z))) + (0.9 if wall == 0 else 0.0):
					continue
				if not along2:
					bh *= (hd - 0.44) / hd
				_block(m, c, Vector3(bh, 0.216, 0.21) if along2 else Vector3(0.21, 0.216, bh), Basis.from_euler(Vector3(0, m.rr(-0.012, 0.012), 0)), "lichen" if m.r() > 0.93 else "stone", m.r())
	_block(m, Vector3(0, 2.78, hd - 0.2), Vector3(1.35, 0.23, 0.3), Basis.from_euler(Vector3(0, 0, 0.02)), "stone", 0.8)
	for sx: float in [-1.0, 1.0]:                             # the pillars of the porch: one whole, one a stump
		var tall := 5 if (sx > 0.0) == (n == 0) else 2
		for d in tall:
			_block(m, Vector3(sx * 1.35, 0.58 + 0.5 * d, hd + 0.35), Vector3(0.25, 0.25, 0.25) * (1.16 if d == 0 else 1.0), Basis.from_euler(Vector3(0, 0.4 * d, 0)), "stone", 0.2 * d)
	for f in 9:                                              # what came down lies about it, half in the ground
		m.stream(n * 5000 + 3000 + f)
		var af: float = m.rr(0.6, 5.7) + PI * 0.5
		var q: Vector3 = Vector3(cos(af) * m.rr(3.0, 3.7), m.rr(-0.1, 0.1), sin(af) * m.rr(3.6, 4.3))
		_block(m, q, Vector3(m.rr(0.28, 0.5), 0.21, 0.22), Basis.from_euler(Vector3(m.rr(-0.4, 0.4), m.rr(0, TAU), m.rr(-0.4, 0.4))), "stone", m.r())
	_block(m, Vector3(0.5, 0.62, -0.6), Vector3(0.5, 0.3, 1.05), Basis.from_euler(Vector3(0, 0.12, 0)), "dark", 0.5)         # the chest within, its lid slid off
	_block(m, Vector3(-0.35, 0.72, -0.5), Vector3(0.52, 0.09, 1.1), Basis.from_euler(Vector3(0, 0.3, 0.55)), "stone", 0.4)
