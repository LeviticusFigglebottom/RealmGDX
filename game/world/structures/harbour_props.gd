class_name HarbourProps
extends RefCounted
## What a harbour is made of (SettlementCity harbour): quays, jetties and the mole with VoxelCraft's pen, boats as fine meshes
## (planks laid lapped over ribs: a hull of voxels is a stair). VoxelCraft.build_prop asks here for a kind it does not know.
##   quay_<stone|ashlar|log|wattle>   8 m of quay: x along the shore, +z out over the water, its deck at y 0, its foot 4 m down
##   jetty_run, jetty_head            8 m of boards on piles running out along +z; its end, with a lantern and mooring posts
##   mole_run, mole_head              8 m of rubble breakwater along x, +z the open water; its round end with a beacon
##   harbour_crane                    a treadwheel crane, its jib out over the water
##   boat_<skiff|fisher|cog|longship|punt>[_sail]   afloat: y 0 the waterline, bow to +z; _sail with her sail set

const PIECES := ["quay_stone", "quay_ashlar", "quay_log", "quay_wattle", "jetty_run", "jetty_head", "mole_run", "mole_head", "harbour_crane"]
## Each hull: length, half beam, sheer above the water amidships, how much it rises at stem and stern, draught, how full its ends
## are (0 sharp both ends, 1 a broad stern), strakes, mast height (0 none), sail width, colours of hull, strake and sail.
const BOATS := {
	"skiff": {"l": 3.9, "b": 0.72, "s": 0.42, "rise": [0.22, 0.12], "d": 0.2, "stern": 0.75, "strakes": 4, "mast": 0.0, "sail": 0.0,
		"hull": ["#6d4f33", "#7a5a3b", "#604429"], "top": ["#3f5a56", "#48655f"], "cloth": ["#cfc3a2"]},
	"punt": {"l": 5.2, "b": 0.6, "s": 0.32, "rise": [0.18, 0.18], "d": 0.12, "stern": 1.0, "strakes": 3, "mast": 0.0, "sail": 0.0,
		"hull": ["#4c3c2a", "#574631", "#403223"], "top": ["#574631", "#4c3c2a"], "cloth": ["#cfc3a2"]},
	"fisher": {"l": 7.6, "b": 1.25, "s": 0.78, "rise": [0.6, 0.35], "d": 0.55, "stern": 0.6, "strakes": 6, "mast": 6.0, "sail": 3.3,
		"hull": ["#5d4329", "#6a4d31", "#523a23"], "top": ["#7d3426", "#8a3c2c"], "cloth": ["#a4532f", "#97492a", "#ad5c37"]},
	"cog": {"l": 14.5, "b": 2.6, "s": 1.9, "rise": [1.25, 1.1], "d": 1.1, "stern": 0.7, "strakes": 9, "mast": 12.0, "sail": 7.6,
		"hull": ["#54402b", "#614b33", "#493724"], "top": ["#2f4a5c", "#38566a"], "cloth": ["#d9cfb2", "#cfc4a5", "#e0d7bd"]},
	"longship": {"l": 16.5, "b": 1.75, "s": 0.95, "rise": [1.9, 1.7], "d": 0.6, "stern": 0.0, "strakes": 7, "mast": 9.0, "sail": 7.0,
		"hull": ["#4a3825", "#56422c", "#3e2f1f"], "top": ["#2d2a28", "#383431"], "cloth": ["#d8cdb0", "#8f2f26"]},
}


static func has(kind: String) -> bool:
	return PIECES.has(kind) or (kind.begins_with("boat_") and BOATS.has(kind.trim_prefix("boat_").trim_suffix("_sail")))


static func build(craft: RefCounted, kind: String, sd: int) -> Dictionary:
	if kind.begins_with("boat_"):
		return _boat(kind.trim_prefix("boat_").trim_suffix("_sail"), kind.ends_with("_sail"), sd)
	match kind:
		"jetty_run", "jetty_head":
			return _jetty(craft, kind == "jetty_head", sd)
		"mole_run":
			return _mole(craft, sd)
		"mole_head":
			return _mole_head(craft, sd)
		"harbour_crane":
			return _crane(craft, sd)
	return _quay(craft, kind.trim_prefix("quay_"), sd)


# ------------------------------------------------------------------ quays, jetties, the mole

static func _pen(craft: RefCounted, sx: int, up: int, sz: int, down: int, sd: int) -> Variant:
	var pen: GDScript = (craft.get_script() as GDScript).get_script_constant_map()["Pen"]
	var p: Variant = pen.new(craft.get("pal"), sx, up + down - 8, sz, sd)
	p.gy = down
	return p


## A piece of one timber or one stone: one shade through (the pen's own box is speckled voxel by voxel).
static func _b(p: Variant, group: StringName, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	p.fill(p.one(group, absi(x0 * 7 + y0 * 3 + z0) % 97), x0, y0, z0, x1, y1, z1)


static func _d(p: Variant, group: StringName, x: int, z: int, y0: int, y1: int, rad: float) -> void:
	p.disc(p.one(group, absi(x * 5 + z + y0) % 97), x, z, y0, y1, rad)


## The prefab of a pen as it stands: no footing is drawn under it, water runs beneath a jetty.
static func _done(craft: RefCounted, p: Variant) -> Dictionary:
	return craft.call("_finish_open", p)


static func _quay(craft: RefCounted, what: String, sd: int) -> Dictionary:
	var p: Variant = _pen(craft, 130, 44, 96, 72, sd)
	const X := 64
	if what == "log":
		# cribs of whole trunks, their ends out, stones between, boards over
		p.slab(&"cobble", -X, -70, 12, X - 1, -5, 24, 5)
		for y in range(-70, -6, 8):
			p.slab(&"trunk", -X, y, 24, X - 1, y + 5, 30, 8)
			for x in range(-56 + 8 * (posmod(y, 16) / 8), 60, 28):
				_b(p, &"oak", x, y + 2, 30, x + 6, y + 7, 34)
		_boards(p, -X, X - 1, -40, 33)
	elif what == "wattle":
		p.slab(&"mud" if (craft.get("pal") as VoxelPalette).groups.has(&"mud") else &"cobble", -X, -70, 14, X - 1, -4, 25, 6)
		for x2 in range(-62, 64, 14):
			_d(p, &"trunk", x2, 30, -70, (6 if posmod(x2, 28) == 0 else -1), 3.0)
		for y2 in range(-64, -5, 3):
			for x3 in range(-X, X):
				var bend := 27 + int(round(1.6 * sin(float(x3) * 0.2244 + (PI if posmod(y2 / 3, 2) == 0 else 0.0))))
				p.fill(p.one(&"oak" if posmod(y2 / 3 + x3 / 40, 3) > 0 else &"plank", absi(y2)), x3, y2, bend, x3, y2 + 1, bend + 1)
		_boards(p, -X, X - 1, -40, 32)
	else:
		var face: StringName = &"ashlar" if what == "ashlar" else &"stone"
		var high := 9 if what == "ashlar" else 7
		p.slab(&"dstone", -X, -70, 14, X - 1, -4, 24, 6)
		# coursed blocks, every other course set off by half, their joints sunk
		var row := 0
		var y3 := -70
		while y3 < -7:
			var x4 := -X - (0 if row % 2 == 0 else 11)
			while x4 < X:
				var w := 20 + int(p.r(row * 40 + x4 + 200) * 6.0)
				p.fill(p.one(face, int(p.r(row * 91 + x4) * 97.0)), maxi(x4, -X), y3, 25, mini(x4 + w - 2, X - 1), mini(y3 + high - 2, -8), 30 + (1 if p.r(row * 7 + x4) > 0.7 else 0))
				x4 += w
			y3 += high
			row += 1
		p.slab(&"dstone", -X, -3, -40, X - 1, -2, 22, 1)
		var z4 := -40
		while z4 < 20:                           # worn flags, broken joints
			var deep := 10 + int(p.r(z4 + 400) * 5.0)
			var x8 := -X - int(p.r(z4 + 77) * 12.0)
			while x8 < X:
				var wide := 11 + int(p.r(x8 * 3 + z4) * 12.0)
				p.fill(p.one(&"cobble" if what == "stone" else face, int(p.r(x8 + z4 * 9) * 97.0)), maxi(x8, -X), -1, z4, mini(x8 + wide - 2, X - 1), -1, mini(z4 + deep - 2, 19))
				x8 += wide
			z4 += deep
		for x5 in range(-X, X, 24):              # the coping, one stone out over the face
			p.fill(p.one(face, x5 / 24 + sd), x5, -7, 20, mini(x5 + 22, X - 1), -1, 33)
		p.fill(p.one(face, 1), -X, -6, 20, X - 1, -2, 31)
	for x6: int in [-44, 0, 44]:                 # fenders, and what a ship is tied to
		_b(p, &"oak", x6 - 2, -58, 32, x6 + 2, -9, 36)
	for x7: int in [-22, 22]:
		if what == "stone" or what == "ashlar":
			_d(p, &"stone", x7, 14, 0, 9, 4.2)
			_d(p, &"stone", x7, 14, 10, 13, 5.4)
		else:
			_d(p, &"trunk", x7, 14, 0, 13, 3.6)
		_d(p, &"rope", x7, 14, 3, 5, 5.0)
	if posmod(sd, 3) == 0:                       # a ladder down to the boats
		for lx: int in [30, 39]:
			_b(p, &"oak", lx, -60, 34, lx + 1, 2, 35)
		for ly in range(-56, 0, 6):
			_b(p, &"oak", 32, ly, 34, 38, ly + 1, 35)
	return _done(craft, p)


static func _boards(p: Variant, x0: int, x1: int, z0: int, z1: int) -> void:
	for x in range(x0, x1 + 1, 5):
		p.fill(p.one(&"plank", int(p.r(x + 300) * 31.0)), x, -3, z0, mini(x + 3, x1), -1, z1 - int(p.r(x) * 2.0))
		p.fill(p.one(&"oak", 0), mini(x + 4, x1), -3, z0, mini(x + 4, x1), -2, z1 - 2)


static func _jetty(craft: RefCounted, head: bool, sd: int) -> Dictionary:
	var hw := 34 if head else 20
	var hl := 40 if head else 64
	var p: Variant = _pen(craft, hw * 2 + 14, 58, hl * 2 + 12, 100, sd)
	for z in range(-hl, hl, 5):
		var short := int(p.r(z + 77) * 3.0)
		p.fill(p.one(&"plank", int(p.r(z + 5) * 31.0)), -hw + short, -3, z, hw - int(p.r(z + 9) * 3.0), -1, mini(z + 3, hl - 1))
	for x: int in [-hw + 4, 0, hw - 6]:
		_b(p, &"oak", x, -7, -hl, x + 2, -4, hl - 1)
	var rows: Array = [-30, 30] if head else [-52, -10, 32]
	for zi in rows.size():
		var z1: int = rows[zi]
		_b(p, &"oak", -hw, -11, z1, hw, -8, z1 + 3)
		for side: int in [-1, 1]:
			var x1 := side * (hw - 2)
			var top := (12 + int(p.r(z1 * side) * 6.0)) if head or zi % 2 == 0 else -1
			p.pole(&"trunk", Vector3(x1 + side * 3, -100, z1 + 1.5), Vector3(x1, top, z1 + 1.5), 3.6, 3.2)
			if top > 0:
				_d(p, &"rope", x1, z1 + 1, 4, 6, 4.8)
		p.pole(&"oak", Vector3(-hw + 3, -44, z1 + 2), Vector3(hw - 3, -12, z1 + 2), 1.5, 1.5)
	if head:
		_b(p, &"oak", -hw + 2, 0, hl - 6, -hw + 4, 44, hl - 4)
		_b(p, &"oak", -hw + 2, 43, hl - 6, -hw + 12, 44, hl - 4)
		_b(p, &"lamp", -hw + 8, 35, hl - 7, -hw + 12, 40, hl - 3)
		_b(p, &"iron", -hw + 7, 41, hl - 8, -hw + 13, 41, hl - 2)
		p.light(int(p.cx) - hw + 10, 37 + int(p.gy), int(p.cz) + hl - 5, Color(1.0, 0.78, 0.46), 1.8, 8.0)
		_d(p, &"plank", hw - 9, -22, 0, 13, 4.8)
		_d(p, &"iron", hw - 9, -22, 3, 3, 5.2)
		_d(p, &"iron", hw - 9, -22, 10, 10, 5.2)
		_b(p, &"plank", hw - 16, 0, -10, hw - 6, 8, 0)
	return _done(craft, p)


## Boulders tipped one on another, a level walk of flags along the top and a low wall to the open water.
static func _mole(craft: RefCounted, sd: int) -> Dictionary:
	var p: Variant = _pen(craft, 130, 24, 64, 8, sd)
	for x in range(-64, 64, 16):
		for z: Array in [[-26, -10], [-9, 7], [8, 24]]:
			p.fill(p.one(&"stone", int(p.r(x * 3 + int(z[0])) * 53.0)), x, -4, z[0], mini(x + 14, 63), -1, z[1])
	p.slab(&"dstone", -64, -5, -26, 63, -4, 24, 2)
	p.slab(&"stone", -64, 0, 17, 63, 11, 25, 6)
	for x2 in range(-64, 64, 22):
		p.fill(p.one(&"ashlar", x2), x2, 12, 15, mini(x2 + 20, 63), 14, 27)
	return _heap(craft, _done(craft, p), sd, 4.0, 0.0)


## A heap of rubble round what stands on it: rows of boulders down either side, or all round when `round_r` is given.
static func _heap(craft: RefCounted, pf: Dictionary, sd: int, half_x: float, round_r: float) -> Dictionary:
	var m := FineMesh.new()
	m.sd = sd
	var pal: VoxelPalette = craft.get("pal")
	var cols := {}
	for g: Array in [["stone", &"stone"], ["dark", &"dstone"], ["wet", &"moss"]]:
		cols[g[0]] = (pal.groups[g[1]] as Array).map(func(id: int) -> Variant: return pal._entries[id][0])
	m.set_groups(cols)
	var col: PackedVector3Array = pf["col"]
	var n := 0
	for row in 7:
		var y := -0.75 - 0.92 * float(row)
		var out := 1.75 + 0.62 * float(row)
		var spots: Array[Vector2] = []
		if round_r > 0.0:
			var many := int(TAU * (round_r + 0.62 * float(row)) / 1.15)
			for k in many:
				spots.append(Vector2.from_angle(TAU * (float(k) + 0.5 * float(row % 2)) / float(many)) * (round_r + 0.62 * float(row)))
		else:
			var x := -half_x + 0.35 + 0.5 * float(row % 2)
			while x < half_x:
				spots.append(Vector2(x, out))
				spots.append(Vector2(x - 0.4, -out))
				x += 1.05
		for q in spots:
			m.stream(n)
			var h := m.r()
			var size := Vector3(m.rr(0.62, 0.95), m.rr(0.5, 0.74), m.rr(0.6, 0.9)) * (1.25 if h > 0.86 else 1.0)
			var turn := Basis.from_euler(Vector3(m.rr(-0.35, 0.35), m.rr(0.0, TAU), m.rr(-0.35, 0.35)))
			_boulder(m, Vector3(q.x + m.rr(-0.15, 0.15), y + m.rr(-0.14, 0.14), q.y + m.rr(-0.2, 0.2)), size, turn, "wet" if row > 0 and h < 0.3 else "dark" if row > 1 or h > 0.7 else "stone", h)
			n += 1
	return _join(pf, m, col)


## A stone: a box with its edges and corners struck off, no two alike.
static func _boulder(m: RefCounted, ce: Vector3, half: Vector3, turn: Basis, role: String, h: float) -> void:
	var cut := 0.22 + 0.16 * h
	var at := func(sx: float, sy: float, sz: float, ax: int) -> Vector3:
		var q := Vector3(sx, sy, sz) * half
		for i in 3:
			if i != ax:
				q[i] -= signf(q[i]) * cut * half[i] * (0.7 + 0.6 * VoxelVolume.hash3(int(sx + 2.0) + i * 3, int(sy + 2.0), int(sz + 2.0) + int(h * 900.0)))
		return ce + turn * q
	for ax in 3:
		for s: float in [-1.0, 1.0]:             # its six faces
			var c := func(u: float, w: float) -> Vector3:
				var k := Vector3.ZERO
				k[ax] = s
				k[(ax + 1) % 3] = u
				k[(ax + 2) % 3] = w
				return at.call(k.x, k.y, k.z, ax)
			var nrm := Vector3.ZERO
			nrm[ax] = s
			_quad(m, c.call(-1.0, -1.0), c.call(1.0, -1.0), c.call(1.0, 1.0), c.call(-1.0, 1.0), turn * nrm, m.col(role, h, 0.92 + 0.12 * s), false, FineMesh.STONE)
		for u2: float in [-1.0, 1.0]:            # its twelve edges
			for w2: float in [-1.0, 1.0]:
				var e := func(along: float, face: int) -> Vector3:
					var k2 := Vector3.ZERO
					k2[ax] = along
					k2[(ax + 1) % 3] = u2
					k2[(ax + 2) % 3] = w2
					return at.call(k2.x, k2.y, k2.z, face)
				var nn := Vector3.ZERO
				nn[(ax + 1) % 3] = u2
				nn[(ax + 2) % 3] = w2
				_quad(m, e.call(-1.0, (ax + 1) % 3), e.call(1.0, (ax + 1) % 3), e.call(1.0, (ax + 2) % 3), e.call(-1.0, (ax + 2) % 3), turn * nn, m.col(role, h, 0.9), false, FineMesh.STONE)
	for i8 in 8:                                # and eight corners
		var g := Vector3(1.0 if i8 & 1 else -1.0, 1.0 if i8 & 2 else -1.0, 1.0 if i8 & 4 else -1.0)
		var a: Vector3 = at.call(g.x, g.y, g.z, 0)
		var b: Vector3 = at.call(g.x, g.y, g.z, 1)
		var d: Vector3 = at.call(g.x, g.y, g.z, 2)
		var nc := (b - a).cross(d - a).normalized()
		if nc.dot(turn * g) < 0.0:
			nc = -nc
		var cc: Color = m.col(role, h, 0.88)
		m.tri(a, b, d, nc, cc, cc, cc, Vector3.ZERO, FineMesh.STONE, Vector2(a.x, a.z))


## A fine mesh as one more surface of a voxel prefab, and as faces of its collision (VoxelCraft._add_poles' way).
static func _join(pf: Dictionary, m: RefCounted, col: PackedVector3Array) -> Dictionary:
	var arr: Array = m.result()["arrays"]
	var mesh: ArrayMesh = pf["mesh"]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_name(mesh.get_surface_count() - 1, mesh.surface_get_name(0))
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		col.append(v[k])
	pf["col"] = col
	return pf


static func _mole_head(craft: RefCounted, sd: int) -> Dictionary:
	var p: Variant = _pen(craft, 92, 150, 92, 8, sd)
	p.disc(p.one(&"dstone", 1), 0, 0, -7, -5, 42.0)
	for ring: Array in [[42.0, 1], [32.0, 5], [22.0, 9]]:
		p.disc(p.one(&"stone", int(ring[1])), 0, 0, -4, -1, float(ring[0]))
	p.disc(p.one(&"stone", 2), 0, 0, 0, 6, 26.0)
	for y in range(7, 96, 7):                   # the beacon: a drum of coursed stone, drawing in
		p.disc(p.one(&"stone", int(p.r(y) * 41.0)), 0, 0, y, y + 6, 19.0 - float(y) * 0.05 + (0.6 if (y / 7) % 2 == 0 else 0.0))
	p.disc(p.one(&"ashlar", 0), 0, 0, 96, 101, 19.0)
	_b(p, &"oak", -5, 7, 17, 5, 34, 20)
	_b(p, &"iron", -6, 30, 20, 6, 31, 20)
	for q: Array in [[-13, -13], [13, -13], [-13, 13], [13, 13]]:
		_b(p, &"oak", int(q[0]) - 1, 102, int(q[1]) - 1, int(q[0]) + 1, 128, int(q[1]) + 1)
	for k in 8:                                 # a small roof of slates over the fire
		_b(p, &"dstone", -19 + k * 2, 129 + k * 2, -19 + k * 2, 19 - k * 2, 130 + k * 2, 19 - k * 2)
	_d(p, &"iron", 0, 0, 102, 108, 9.0)
	_d(p, &"lamp", 0, 0, 109, 113, 6.0)
	p.light(int(p.cx), 114 + int(p.gy), int(p.cz), Color(1.0, 0.66, 0.34), 3.4, 22.0)
	return _heap(craft, _done(craft, p), sd, 0.0, 2.7)


static func _crane(craft: RefCounted, sd: int) -> Dictionary:
	var p: Variant = _pen(craft, 72, 150, 190, 8, sd)
	p.slab(&"stone", -22, -4, -30, 22, 2, 14, 4)
	p.pole(&"oak", Vector3(0, 0, 0), Vector3(0, 118, 0), 5.0, 4.0)
	for q: Array in [[-18, -22], [18, -22], [-18, 10], [18, 10]]:
		p.pole(&"oak", Vector3(q[0], 2, q[1]), Vector3(0, 74, 0), 2.6, 2.2)
	p.pole(&"oak", Vector3(0, 112, -34), Vector3(0, 134, 78), 3.6, 2.6)
	p.pole(&"oak", Vector3(0, 66, 2), Vector3(0, 124, 40), 2.4, 2.2)
	for k in 14:                                # the wheel a man walks in
		var a := TAU * float(k) / 14.0
		var b := TAU * float(k + 1) / 14.0
		for x: float in [-11.0, 11.0]:
			p.pole(&"plank", Vector3(x, 27.0 + sin(a) * 23.0, -18.0 + cos(a) * 23.0), Vector3(x, 27.0 + sin(b) * 23.0, -18.0 + cos(b) * 23.0), 1.7, 1.7)
		p.pole(&"plank", Vector3(-11, 27.0 + sin(a) * 22.0, -18.0 + cos(a) * 22.0), Vector3(11, 27.0 + sin(a) * 22.0, -18.0 + cos(a) * 22.0), 1.2, 1.2)
	p.pole(&"rope", Vector3(0, 132, 74), Vector3(0, 34, 74), 0.6, 0.6)
	p.pole(&"rope", Vector3(0, 132, 74), Vector3(0, 48, -14), 0.6, 0.6)
	_b(p, &"plank", -8, 18, 66, 8, 32, 82)
	_b(p, &"rope", -9, 24, 65, 9, 25, 83)
	return _done(craft, p)


# ------------------------------------------------------------------ boats

const FineMesh := preload("res://world/nature/fine_mesh.gd")


## Half the beam at `t` (0 stern, 1 stem).
static func _beam(h: Dictionary, t: float) -> float:
	var u := 2.0 * t - 1.0
	var sharp := pow(maxf(1.0 - absf(u) * absf(u) * absf(u), 0.0), 0.8)
	if u < 0.0:
		sharp = maxf(sharp, float(h["stern"]) * 0.78 * (1.0 + u * 0.12))
	return float(h["b"]) * sharp


static func _sheer(h: Dictionary, t: float) -> float:
	var u := 2.0 * t - 1.0
	return float(h["s"]) + float((h["rise"] as Array)[0 if u > 0.0 else 1]) * absf(u) * absf(u) * absf(u)


static func _keel(h: Dictionary, t: float) -> float:
	var u := 2.0 * t - 1.0
	var up := maxf(absf(u) - 0.55, 0.0) / 0.45
	return -float(h["d"]) + up * up * (float(h["d"]) + _sheer(h, t) * 0.55)


## A point of the hull: `t` along it, `w` from the sheer (0) round the bilge to the keel (1), `side` -1 or 1.
static func _at(h: Dictionary, t: float, w: float, side: float) -> Vector3:
	var top := _sheer(h, t)
	var bot := _keel(h, t)
	var a := w * PI * 0.5
	var x := _beam(h, t) * lerpf(cos(a), sqrt(maxf(cos(a), 0.0)), 0.45)
	return Vector3(side * x, top + (bot - top) * lerpf(sin(a), w, 0.35), (t - 0.5) * float(h["l"]))


static func _quad(m: RefCounted, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color, both := false, kind := FineMesh.WOOD) -> void:
	var nm := (b - a).cross(d - a) + (d - c).cross(b - c)
	if nm.length() < 1e-9:
		return
	nm = nm.normalized()
	if nm.dot(out) < 0.0:
		nm = -nm
	var mid := (a + b + c + d) * 0.25
	m.tri(a, b, c, nm, col, col, col, Vector3.ZERO, kind, Vector2(mid.x, mid.z), both)
	m.tri(a, c, d, nm, col, col, col, Vector3.ZERO, kind, Vector2(mid.x, mid.z), both)


static func _beam_box(m: RefCounted, lo: Vector3, hi: Vector3, col: Color) -> void:
	var p := func(i: int) -> Vector3: return Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z)
	for f: Array in [[0, 1, 3, 2, Vector3(0, 0, -1)], [4, 5, 7, 6, Vector3(0, 0, 1)], [0, 1, 5, 4, Vector3(0, -1, 0)], [2, 3, 7, 6, Vector3(0, 1, 0)], [0, 2, 6, 4, Vector3(-1, 0, 0)], [1, 3, 7, 5, Vector3(1, 0, 0)]]:
		_quad(m, p.call(f[0]), p.call(f[1]), p.call(f[2]), p.call(f[3]), f[4], col)


static func _boat(what: String, sailing: bool, sd: int) -> Dictionary:
	var h: Dictionary = BOATS[what]
	var m := FineMesh.new()
	m.sd = sd
	m.set_groups({"hull": h["hull"], "top": h["top"], "cloth": h["cloth"], "spar": ["#7b6245", "#6c553b"], "rope": ["#8e7a52", "#7d6a45"], "deck": ["#8a7150", "#7d6546", "#967c59"], "iron": ["#3b3a3a"], "straw": ["#a48d5b"], "red": ["#8f2f26"], "pale": ["#cfc3a2"]})
	var ns := 18
	var nk := int(h["strakes"])
	var lap := 0.022 + float(h["b"]) * 0.006
	# ---- the planking, each strake lapped over the one below, and the skin inside
	for side: float in [-1.0, 1.0]:
		for j in nk:
			var w0 := float(j) / float(nk)
			var w1 := float(j + 1) / float(nk)
			for i in ns:
				var t0 := float(i) / float(ns)
				var t1 := float(i + 1) / float(ns)
				var a := _at(h, t0, w0, side)
				var b := _at(h, t1, w0, side)
				var c := _at(h, t1, w1, side)
				var d := _at(h, t0, w1, side)
				var out := Vector3(side, -0.6 * w1, 0.0).normalized()
				var shade := m.col("top" if j == 0 else "hull", VoxelVolume.hash3(j * 5 + int(side), i / 5, sd), 1.0 - 0.06 * float(j % 2))
				var c2 := c + out * lap
				var d2 := d + out * lap
				_quad(m, a, b, c2, d2, out, shade)
				if j < nk - 1:
					_quad(m, d2, c2, c, d, Vector3(0, -1, 0), Color(shade.r * 0.5, shade.g * 0.5, shade.b * 0.5))
				var inn := -out * 0.045
				_quad(m, a + inn, b + inn, c + inn, d + inn, -out, m.col("deck", VoxelVolume.hash3(i / 6, j, sd + 3), 0.72))
		for i2 in ns:                            # the gunwale
			var a2 := _at(h, float(i2) / float(ns), 0.0, side)
			var b2 := _at(h, float(i2 + 1) / float(ns), 0.0, side)
			var o2 := Vector3(side * 0.05, 0, 0)
			var u2 := Vector3(0, 0.05, 0)
			var gc := m.col("spar", 0.3)
			_quad(m, a2 + o2 + u2, b2 + o2 + u2, b2 - o2 + u2, a2 - o2 + u2, Vector3.UP, gc)
			_quad(m, a2 + o2 + u2, b2 + o2 + u2, b2 + o2 - u2, a2 + o2 - u2, Vector3(side, 0, 0), gc)
			_quad(m, a2 - o2 + u2, b2 - o2 + u2, b2 - o2 - u2, a2 - o2 - u2, Vector3(-side, 0, 0), gc)
	# ---- a broad stern is closed with a transom
	if float(h["stern"]) > 0.0:
		for j3 in nk:
			_quad(m, _at(h, 0.0, float(j3) / nk, -1.0), _at(h, 0.0, float(j3) / nk, 1.0), _at(h, 0.0, float(j3 + 1) / nk, 1.0), _at(h, 0.0, float(j3 + 1) / nk, -1.0), Vector3(0, 0, -1), m.col("hull", VoxelVolume.hash3(j3, 3, sd)), true)
	# ---- the keel, and stem and stern posts
	var spine := PackedVector3Array()
	var thick := PackedFloat32Array()
	var post := 0.07 + float(h["b"]) * 0.036
	for i4 in range(ns + 1):
		var t4 := float(i4) / float(ns)
		spine.append(Vector3(0, _keel(h, t4) - post * 0.15, (t4 - 0.5) * float(h["l"])))
		thick.append(post)
	var stem := _at(h, 1.0, 0.0, 1.0)
	spine.append(Vector3(0, stem.y + 0.12, stem.z + post))
	thick.append(post)
	if what == "longship":                     # the stem goes up and curls over, a beast's head on it
		for q: Array in [[0.75, 0.28], [1.35, 0.3], [1.75, 0.08], [1.85, -0.25]]:
			spine.append(Vector3(0, stem.y + float(q[0]), stem.z + float(q[1])))
			thick.append(post * (1.15 - 0.2 * float(q[0])))
		var tail := PackedVector3Array()
		var tr := PackedFloat32Array()
		var st := _at(h, 0.0, 0.0, 1.0)
		for q2: Array in [[-0.3, 0.1], [0.6, -0.2], [1.2, -0.12], [1.5, 0.2], [1.35, 0.45]]:
			tail.append(Vector3(0, st.y + float(q2[0]), st.z + float(q2[1])))
			tr.append(post * (1.0 - 0.3 * maxf(float(q2[0]), 0.0)))
		m.limb(tail, tr, "spar", 6)
		m.limb(PackedVector3Array([Vector3(0, stem.y + 1.86, stem.z - 0.2), Vector3(0, stem.y + 1.8, stem.z + 0.25), Vector3(0, stem.y + 1.62, stem.z + 0.55)]), PackedFloat32Array([0.13, 0.15, 0.06]), "spar", 6)
	m.limb(spine, thick, "spar", 6)
	# ---- inside: ribs, thwarts or a deck
	var decked := what in ["cog", "longship", "fisher"]
	var deck_y := 0.12 if what != "cog" else float(h["s"]) - 0.85
	for i5 in range(1, ns):
		var t5 := float(i5) / float(ns)
		if not decked and i5 % 3 != 0:
			continue
		for side5: float in [-1.0, 1.0]:
			for j5 in 5:
				var a5 := _at(h, t5, float(j5) / 5.0, side5) * Vector3(0.94, 1, 1)
				var b5 := _at(h, t5, float(j5 + 1) / 5.0, side5) * Vector3(0.94, 1, 1)
				_quad(m, a5 + Vector3(0, 0, 0.03), b5 + Vector3(0, 0.02, 0.03), b5 + Vector3(0, 0.02, -0.03), a5 + Vector3(0, 0, -0.03), Vector3(-side5, 0.3, 0), m.col("spar", 0.7, 0.8), true)
	if decked:
		var nb := ns * 2
		for i6 in range(1, nb - 1):
			var ta := float(i6) / float(nb)
			var tb := float(i6 + 1) / float(nb) - 0.0025
			if _keel(h, ta) > deck_y - 0.05 or _keel(h, tb) > deck_y - 0.05:
				continue
			var xa := _width_at(h, ta, deck_y) - 0.03
			var xb := _width_at(h, tb, deck_y) - 0.03
			var za := (ta - 0.5) * float(h["l"])
			var zb := (tb - 0.5) * float(h["l"])
			_quad(m, Vector3(-xa, deck_y, za), Vector3(xa, deck_y, za), Vector3(xb, deck_y, zb), Vector3(-xb, deck_y, zb), Vector3.UP, m.col("deck", VoxelVolume.hash3(i6, 1, sd)), true)
	else:
		for tz: float in ([0.25, 0.5, 0.72] if what == "skiff" else [0.2, 0.8]):
			var y6 := _sheer(h, tz) - 0.17
			var x6 := _width_at(h, tz, y6) - 0.02
			var z6 := (tz - 0.5) * float(h["l"])
			_beam_box(m, Vector3(-x6, y6 - 0.03, z6 - 0.12), Vector3(x6, y6, z6 + 0.12), m.col("deck", tz))
		for sx: float in [-1.0, 1.0]:            # her oars, shipped
			m.limb(PackedVector3Array([Vector3(sx * 0.2, _sheer(h, 0.5) - 0.11, -1.1), Vector3(sx * 0.3, _sheer(h, 0.5) - 0.11, 1.0)]), PackedFloat32Array([0.025, 0.02]), "spar", 5)
			_beam_box(m, Vector3(sx * 0.3 - 0.07, _sheer(h, 0.5) - 0.12, 0.95), Vector3(sx * 0.3 + 0.07, _sheer(h, 0.5) - 0.1, 1.45), m.col("spar", 0.2))
	if what == "cog":                          # the castles fore and aft
		_castle(m, h, 0.02, 0.24, _sheer(h, 0.1) + 0.75)
		_castle(m, h, 0.84, 0.965, _sheer(h, 0.9) + 0.55)
		_beam_box(m, Vector3(-0.7, deck_y, -1.2), Vector3(0.7, deck_y + 0.35, 0.6), m.col("deck", 0.1, 0.8))
	if what == "longship":
		for i7 in 14:                            # the shields along her sides
			var t7 := 0.2 + float(i7 / 2) * 0.1
			var s7 := -1.0 if i7 % 2 == 0 else 1.0
			var c7 := _at(h, t7, 0.06, s7) + Vector3(s7 * 0.1, 0.02, 0)
			_disc(m, c7, 0.4, Vector3(s7, 0, 0), m.col("red" if (i7 / 2) % 2 == 0 else "pale", 0.0), m.col("iron", 0.0))
	if what == "fisher":
		_beam_box(m, Vector3(-0.5, deck_y, -1.9), Vector3(0.35, deck_y + 0.3, -1.2), m.col("rope", 0.0, 0.8))
		_disc(m, Vector3(0.5, deck_y + 0.02, 1.6), 0.3, Vector3.UP, m.col("rope", 0.6), m.col("straw", 0.0))
	# ---- mast, yard, sail and stays
	var mh := float(h["mast"])
	if mh > 0.0:
		var mz := float(h["l"]) * 0.04
		var foot := Vector3(0, _keel(h, 0.54) + 0.1, mz)
		var head := Vector3(0, mh, mz - 0.1)
		m.limb(PackedVector3Array([foot, foot.lerp(head, 0.5), head]), PackedFloat32Array([0.05 + mh * 0.011, 0.045 + mh * 0.009, 0.05]), "spar", 7)
		var hw := float(h["sail"]) * 0.5
		var yy := mh * 0.93
		var yz := mz + 0.14
		m.limb(PackedVector3Array([Vector3(-hw * 1.06, yy, yz), Vector3(0, yy + 0.04, yz), Vector3(hw * 1.06, yy, yz)]), PackedFloat32Array([0.04, 0.05 + mh * 0.004, 0.04]), "spar", 6)
		if sailing:
			_sail(m, what, hw, yy - 0.05, maxf(float(h["s"]) + 0.55, mh * 0.2), yz + 0.05, sd)
		else:
			var roll := PackedVector3Array()
			var rr := PackedFloat32Array()
			for k in 13:
				var u := float(k) / 12.0 * 2.0 - 1.0
				roll.append(Vector3(u * hw, yy - 0.13 - 0.05 * absf(sin(float(k) * 1.57)), yz + 0.03))
				rr.append((0.06 + mh * 0.013) * (1.0 - 0.45 * absf(u)) * (0.86 if k % 2 == 1 else 1.0))
			m.limb(roll, rr, "cloth", 8, 0.12)
		for sd2: float in [-1.0, 1.0]:
			m.limb(PackedVector3Array([Vector3(0, mh * 0.96, mz - 0.1), _at(h, 0.4, 0.0, sd2)]), PackedFloat32Array([0.014, 0.014]), "rope", 4)
			m.limb(PackedVector3Array([Vector3(0, mh * 0.96, mz - 0.1), _at(h, 0.5, 0.0, sd2)]), PackedFloat32Array([0.014, 0.014]), "rope", 4)
		m.limb(PackedVector3Array([Vector3(0, mh * 0.97, mz), Vector3(0, stem.y, stem.z)]), PackedFloat32Array([0.016, 0.016]), "rope", 4)
		m.limb(PackedVector3Array([Vector3(0, mh * 0.97, mz), Vector3(0, _sheer(h, 0.0), -float(h["l"]) * 0.5)]), PackedFloat32Array([0.016, 0.016]), "rope", 4)
	if what != "punt" and what != "skiff":     # the steering oar on her right, a rudder behind a cog
		if what == "cog":
			_beam_box(m, Vector3(-0.06, -1.0, -float(h["l"]) * 0.5 - 0.55), Vector3(0.06, 1.6, -float(h["l"]) * 0.5 - 0.02), m.col("spar", 0.6))
		else:
			var so := _at(h, 0.09, 0.0, -1.0)
			m.limb(PackedVector3Array([so + Vector3(-0.08, 0.6, 0.1), so + Vector3(-0.12, -float(h["s"]) - 0.5, -0.25)]), PackedFloat32Array([0.045, 0.05]), "spar", 5)
	var arr: Array = m.result()["arrays"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col := PackedVector3Array()
	for k2: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		col.append(v[k2])
	return {"mesh": mesh, "col": col, "size": Vector3(float(h["b"]) * 2.0, maxf(mh, 1.0) + float(h["d"]), float(h["l"])), "lights": [], "hooks": [], "flames": []}


## Half the hull's width inside at height `y`.
static func _width_at(h: Dictionary, t: float, y: float) -> float:
	var lo := 0.0
	var hi := 1.0
	for _k in 12:
		var w := (lo + hi) * 0.5
		if _at(h, t, w, 1.0).y > y:
			lo = w
		else:
			hi = w
	return _at(h, t, lo, 1.0).x


static func _castle(m: RefCounted, h: Dictionary, t0: float, t1: float, y: float) -> void:
	var n := 5
	for i in n:
		var a := lerpf(t0, t1, float(i) / n)
		var b := lerpf(t0, t1, float(i + 1) / n)
		var xa := _beam(h, a) + 0.1
		var xb := _beam(h, b) + 0.1
		var za := (a - 0.5) * float(h["l"])
		var zb := (b - 0.5) * float(h["l"])
		_quad(m, Vector3(-xa, y, za), Vector3(xa, y, za), Vector3(xb, y, zb), Vector3(-xb, y, zb), Vector3.UP, m.col("deck", float(i) / n), true)
		for s: float in [-1.0, 1.0]:
			var c: Color = m.col("top", float(i % 2) * 0.6)
			_quad(m, Vector3(s * xa, y - 0.25, za), Vector3(s * xb, y - 0.25, zb), Vector3(s * xb, y + 0.5, zb), Vector3(s * xa, y + 0.5, za), Vector3(s, 0, 0), c, true)
			if i % 2 == 0:                       # its battlement
				_beam_box(m, Vector3(minf(s * xa, s * xb) - 0.03, y + 0.5, za), Vector3(maxf(s * xa, s * xb) + 0.03, y + 0.85, zb), c)
	for e: Array in [[t0, -1.0], [t1, 1.0]]:
		var xe := _beam(h, e[0]) + 0.1
		var ze := (float(e[0]) - 0.5) * float(h["l"])
		_quad(m, Vector3(-xe, y - 0.25, ze), Vector3(xe, y - 0.25, ze), Vector3(xe, y + 0.6, ze), Vector3(-xe, y + 0.6, ze), Vector3(0, 0, e[1]), m.col("top", 0.1), true)


static func _disc(m: RefCounted, c: Vector3, r: float, nrm: Vector3, col: Color, boss: Color) -> void:
	var s := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := nrm.cross(s).normalized()
	for ring: Array in [[r, 0.0, col], [r * 0.28, 0.05, boss]]:
		for k in 12:
			var a := TAU * float(k) / 12.0
			var b := TAU * float(k + 1) / 12.0
			var o := c + nrm * float(ring[1])
			m.tri(o + nrm * 0.03, o + (s * cos(a) + u * sin(a)) * float(ring[0]), o + (s * cos(b) + u * sin(b)) * float(ring[0]), nrm, ring[2], ring[2], ring[2], Vector3.ZERO, FineMesh.WOOD, Vector2(o.x, o.z), true)


## A square sail full of wind: it bellies forward, wider at its foot, in cloths sewn side by side.
static func _sail(m: RefCounted, what: String, hw: float, y1: float, y0: float, z: float, sd: int) -> void:
	var nx := 12
	var ny := 7
	var at := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx * 2.0 - 1.0
		var w := float(j) / ny
		var belly := (1.0 - u * u * 0.75) * sin(PI * clampf(w * 0.86 + 0.02, 0.0, 1.0)) * hw * 0.5
		return Vector3(u * hw * (0.94 + 0.1 * w), lerpf(y1, y0, w) + 0.18 * u * u * w, z + belly)
	for i in nx:
		for j in ny:
			var c: Color = m.col("cloth", 0.0 if (i / 2) % 2 == 0 else 0.99) if what == "longship" else m.col("cloth", VoxelVolume.hash3(i, j / 3, sd))
			_quad(m, at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1), Vector3(0, 0, 1), c, true)
