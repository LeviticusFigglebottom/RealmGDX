extends PeopleWalls
## The stone kit of the peoples' town walls (PeopleWalls):
##   clanfolk   a battered drystone ring whose breast hangs like a rope from standing stone to standing stone, one to a family,
##              slabs on edge along it; its towers small brochs, the wall head climbing round them like a snail's shell
##   forgefolk  fitted basalt cut like an anvil (broad foot, waist, a head thrust out), iron ribs, and along the walk a row of
##              vent stacks, tall and short, with fire in their mouths; the gate a drop hammer between two of them

const PIECES := {
	&"wall_clanfolk": Vector3i(128, 132, 56), &"gate_clanfolk": Vector3i(168, 172, 128), &"tower_clanfolk": Vector3i(96, 176, 96), &"shut_clanfolk": Vector3i(168, 172, 128), &"breach_clanfolk": Vector3i(128, 132, 96),
	&"wall_forgefolk": Vector3i(128, 146, 60), &"gate_forgefolk": Vector3i(168, 188, 128), &"tower_forgefolk": Vector3i(96, 194, 96), &"shut_forgefolk": Vector3i(168, 188, 128), &"breach_forgefolk": Vector3i(128, 146, 100),
}


static func _r(a: int, b: int, c: int) -> float:
	return VoxelVolume.hash3(a, b, c)


## mass(), but nothing at all where the block lies outside the lot.
func bit(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName, i := 0) -> void:
	if x1 < x0 or y1 < y0 or z1 < z0 or x1 < 0 or z1 < 0 or x0 >= w or z0 >= d:
		return
	mass(x0, y0, z0, x1, y1, z1, g, i)


func cut(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	clear(maxi(x0, 0), y0, maxi(z0, 0), mini(x1, w - 1), y1, mini(z1, d - 1))


# ------------------------------------------------------------------ clanfolk

const DRY: Array = [[&"drystone", 0], [&"drystone", 1], [&"drystone", 2], [&"drystone", 0], [&"found", 0], [&"found", 1], [&"cobble", 0], [&"drystone", 1]]
const FAMILY_X := 15                   # where a run's standing stone is


func _dry(k: float) -> Array:
	return DRY[int(k * 0.999 * float(DRY.size()))]


## Dry courses along x with their face at z(y), stones out by `way_z`; `mend` is a slump built up again in paler stone.
func _dyke(y0: int, y1: int, face: Callable, way_z: int, salt: int, mend := -1) -> void:
	var y := y0
	var row := 0
	while y <= y1:
		var hgt := 4 + int(_r(row, 3, salt) * 3.0)
		var z := int(face.call(y))
		if way_z < 0:                                              # the town's side is pointed flush: a groove costs the mesh dear
			mass(0, y, z, w - 1, mini(y + hgt - 1, y1), z + 4, &"drystone", 3)
		var x := -int(_r(row, 7, salt) * 14.0)
		while x < w:
			var long := 9 + int(_r(row, x + 300, salt + 1) * 14.0)
			var out := z + (way_z if _r(row, x + 300, salt + 2) > (0.7 if way_z > 0 else 0.9) else 0)
			var s := _dry(_r(row, x + 300, salt + 3))
			if mend >= 0 and y > 22 and absf(float(x + long / 2 - mend)) < float(y - 16) * 0.42:
				s = [&"pebble", int(_r(row, x, salt) * 2.0)]
			bit(x, y, mini(z - way_z, out), x + long - 2, mini(y + hgt - 2, y1), maxi(z - way_z, out), s[0], s[1])
			x += long
		y += hgt
		row += 1


## A slab on edge, leaning along x, its head cut aslant.
func _slab_up(x: int, z0: int, z1: int, wide: int, y0: int, y1: int, lean: float, s: Array) -> void:
	for y in range(y0, y1 + 1, 2):
		var o := int(float(y - y0) * lean)
		var off := maxi(0, (y - y1 + wide / 2))                    # the slant
		bit(x + o + off, y, z0, x + o + wide - 1, mini(y + 1, y1), z1, s[0], s[1])


## The breast's height over the ground at x: it hangs between the family stones.
func _hang(x: int) -> int:
	var u := absf(fposmod(float(x - FAMILY_X) + 64.0, 128.0) - 64.0) / 64.0
	return 77 + int(20.0 * (1.0 - u) * (1.0 - u))


## A family's own stone, rough and leaning a little, its plaid tied round it.
func _family_stone(x: int, z: int, y0: int, y1: int, half: int, colour: int) -> void:
	var yb := y1 - 27
	for y in range(y0, y1 + 1):
		var t := float(y - y0) / float(y1 - y0)
		var cell := y / 7
		var l := x - half + int(t * 4.0) + int(_r(cell, 2, x) * 2.0) + maxi(0, (y - y1 + 14) * 3 / 5)
		var rr := x + half + int(t * 2.0) - int(_r(cell, 3, x) * 2.0) - maxi(0, (y - y1 + 4))
		var hz := 5 - int(t * 1.8)
		bit(l, y, z - hz, rr, y, z + hz, &"stone", 1)
		if y >= yb and y < yb + 5:                                       # one voxel proud of the stone: a cloth, not a collar
			var g := &"linen" if y == yb + 2 else &"rug"
			bit(l - 1, y, z - hz - 1, rr + 1, y, z + hz + 1, g, 1 if y == yb + 2 else colour)
	bit(x + 1, yb - 12, z + 5, x + 4, yb, z + 5, &"rug", colour)          # its ends hanging
	bit(x - 3, yb - 8, z + 5, x - 1, yb, z + 5, &"rug", colour)
	bit(x + 1, yb - 10, z + 5, x + 4, yb - 10, z + 5, &"linen", 1)


func _wall_clanfolk() -> void:
	var fo := func(y: int) -> int: return 50 - int(13.0 * pow(clampf(float(y) / 62.0, 0.0, 1.0), 0.6))
	var fi := func(y: int) -> int: return 7 + int(5.0 * clampf(float(y) / 62.0, 0.0, 1.0))
	for y in range(-8, 62):
		mass(0, y, int(fi.call(y)) + 1, w - 1, y, int(fo.call(y)) - 1, &"drystone", 3)
	_dyke(-8, 61, fo, 1, 11, 92)
	_dyke(-8, 61, fi, -1, 31)
	for x in range(0, w, 16):                                     # stones that go right through and bind it, a row at half height
		var r := _r(x, 5, 6)
		var z := int(fo.call(32))
		bit(x + 3, 32 + int(r * 2.0), z - 2, x + 9 + int(r * 5.0), 34 + int(r * 2.0), z + 3, &"found", int(r * 9.0))
		if r > 0.55:
			bit(x + 4, 35 + int(r * 2.0), z, x + 8, 35 + int(r * 2.0), z + 2, &"moss", 0)
	for k in 9:                                                   # and the same made into a climb, on the inner side
		var y2 := 5 + k * 6
		bit(38 + k * 9, y2, 0, 46 + k * 9, y2 + 2, 12, &"found", k)
	# the walk, and the breast hung from stone to stone
	for x2 in range(0, w, 14):
		bit(x2, 61, 11, x2 + 12, 62, 24, &"slab", x2 / 14)
		bit(x2 - 6, 61, 25, x2 + 6, 62, 34, &"slab", x2 / 14 + 2)
	mass(0, 60, 12, w - 1, 61, 34, &"drystone", 3)
	for x3 in range(0, w, 4):
		bit(x3, 61, 32, x3 + 3, _hang(x3 + 2) - 2, 36, &"drystone", 3)
	var y3 := 62
	var row := 0
	while y3 < 98:
		var x4 := -int(_r(row, 8, 51) * 12.0)
		while x4 < w:
			var long := 8 + int(_r(row, x4 + 300, 52) * 9.0)
			if y3 + 3 <= _hang(x4 + long / 2):
				var s := _dry(_r(row, x4 + 300, 53))
				bit(x4, y3, 31, x4 + long - 2, y3 + 3, 37, s[0], s[1])
			x4 += long
		y3 += 5
		row += 1
	var x5 := 0                                                      # the coping: slabs on edge, all leaning one way
	var n := 0
	while x5 < 128:
		var wide := mini(6 + int(_r(n, 4, 61) * 5.0), 128 - x5)
		var up := 9 + int(_r(n, 4, 62) * 9.0)
		var s2 := _dry(_r(n, 4, 63))
		for o: int in [0, -128]:
			var y4 := _hang(x5 + wide / 2) - 3
			_slab_up(x5 + o, 30 - n % 2, 38 + n % 2, wide - 1, y4, y4 + up, 0.28, s2)
		x5 += wide
		n += 1
	cut(FAMILY_X - 9, 80, 28, FAMILY_X + 11, h - 1, 41)
	_family_stone(FAMILY_X, 34, 58, 127, 9, sd)
	# a sheep's way at the foot, stopped with a slab since the feud
	cut(56, 0, 43, 67, 13, d - 1)
	mass(52, 14, 42, 71, 18, 50, &"found", 2)
	_slab_up(57, 43, 45, 9, -2, 12, 0.1, [&"slab", 2])
	# a plaid airing over the inner edge
	mass(100, 46, 9, 111, 63, 10, &"rug", sd + 1)
	mass(100, 63, 9, 111, 63, 15, &"rug", sd + 1)
	mass(103, 46, 9, 104, 63, 9, &"rug", sd + 2)
	watch = [[72, 63, 23]]
	door = [cx, 1, 50, 12, 30]


## A small broch: round, drawn in like a bell, solid to its floor; the wall head climbs once round it from `low` to `high`,
## beginning at the angle `start`, turning by `turn`, with slabs on edge all the way.
func _small_broch(x: int, z: int, r0: float, r1: float, floor_y: int, low: int, high: int, start: float, turn: int, thick: float, salt: int) -> void:
	var y := -8
	var row := 0
	var radius := func(yy: int) -> float: return r0 - (r0 - r1) * pow(clampf(float(yy) / float(low), 0.0, 1.0), 0.62)
	var head := func(a: float) -> int:
		var u := fposmod((a - start) * float(turn), TAU) / TAU
		return low + int(floor(u * 22.0) / 22.0 * float(high - low))
	while y <= high:
		var hgt := 4 + int(_r(row, 3, salt) * 3.0)
		var r: float = radius.call(y)
		var n := maxi(6, int(TAU * r / 13.0))
		for iz in range(int(z - r) - 1, int(z + r) + 2):
			for ix in range(int(x - r) - 1, int(x + r) + 2):
				var v := Vector2(ix - x, iz - z)
				var q := v.length()
				if q > r + 0.4 or (y > floor_y and q < r - thick):
					continue
				var a := atan2(v.y, v.x)
				var top: int = high if y + hgt <= low else int(head.call(a))
				if y > top:
					continue
				if q < r - 1.0:
					bit(ix, y, iz, ix, mini(mini(y + hgt - 1, top), h - 1) if q >= r - thick else mini(y + hgt - 1, floor_y), iz, &"drystone", 3)
					continue
				var al := (a + PI) / TAU * float(n) + _r(row, 5, salt)
				if fposmod(al, 1.0) * TAU * r / float(n) < 1.0:
					continue
				var s := _dry(_r(row, posmod(int(al), n), salt + 4))
				bit(ix, y, iz, ix, mini(y + hgt - 2, top), iz, s[0], s[1])
		y += hgt
		row += 1
	var rt: float = radius.call(high)                             # the slabs along the head
	for iz2 in range(int(z - rt) - 2, int(z + rt) + 3):
		for ix2 in range(int(x - rt) - 2, int(x + rt) + 3):
			var v2 := Vector2(ix2 - x, iz2 - z)
			var q2 := v2.length()
			var a2 := atan2(v2.y, v2.x)
			var k := int((a2 + PI) / TAU * 22.0)
			if q2 > rt + 1.0 + float(k % 2) or q2 < rt - thick + float(k % 3):
				continue
			if fposmod((a2 + PI) / TAU * 22.0, 1.0) * TAU * rt / 22.0 < 1.0:
				continue
			var y1: int = head.call((float(k) + 0.5) / 22.0 * TAU - PI)
			var s2 := _dry(_r(k, 9, salt + 7))
			bit(ix2, y1 - 2, iz2, ix2, y1 + 3 + int(_r(k, 11, salt) * 6.0), iz2, s2[0], s2[1])
	for iz3 in range(int(z - rt), int(z + rt) + 1):                # flags on its floor
		for ix3 in range(int(x - rt), int(x + rt) + 1):
			if Vector2(ix3 - x, iz3 - z).length() < rt - thick:
				bit(ix3, floor_y, iz3, ix3, floor_y, iz3, &"slab", (ix3 / 9) * 3 + iz3 / 7)


## The ladder of holes a broch has over its door: they take the weight off the lintel.
func _voids(x: int, z0: int, z1: int, y0: int, n: int) -> void:
	for k in n:
		cut(x - 3, y0 + k * 11, z0, x + 3, y0 + k * 11 + 6, z1)


func _tower_clanfolk() -> void:
	_small_broch(cx, cz, 46.0, 30.0, 92, 104, 142, PI * 0.28, -1, 8.0, 71)
	_voids(cx, cz + 28, d - 1, 40, 4)
	# the low door, on the town's side, under a three-cornered stone
	cut(cx - 8, 1, 0, cx + 8, 30, 16)
	for k in 17:
		mass(cx - 17 + k, 31 + k, 5, cx + 17 - k, 31 + k, 14, &"stone", 1)
	mass(cx - 8, 0, 13, cx + 8, 30, 15, &"oak", 1)
	mass(cx - 8, 7, 12, cx + 8, 9, 12, &"doak", 0)
	mass(cx - 8, 22, 12, cx + 8, 24, 12, &"doak", 0)
	# the stone of the family that keeps it, at the head of the climb
	_family_stone(cx + 13, cz + 22, 90, 174, 7, sd)
	watch = [[cx, 93, cz]]
	door = [cx, 1, cz + 46, 12, 30]


## A heap of stones laid by who came through, a pole in it hung with rags.
func _rag_cairn(x: int, z: int) -> void:
	for k in 6:
		var r := 14.0 - float(k) * 2.1
		for iz in range(int(z - r), int(z + r) + 1):
			for ix in range(int(x - r), int(x + r) + 1):
				var q := Vector2(ix - x, iz - z).length() + _r(ix / 5, iz / 5, k) * 2.0
				if q <= r:
					var s := _dry(_r(ix / 5 + k, iz / 5, 81 + k))
					bit(ix, (k * 4 if k > 0 else -4), iz, ix, k * 4 + 3, iz, s[0], s[1])
	rod(Vector3(x, 16, z), Vector3(x + 2, 80, z), 1.6, &"oak")
	var hue: Array = [[&"rug", 0], [&"linen", 0], [&"rug", 1], [&"rug", 2], [&"linen", 1], [&"rug", 0]]
	for k2 in 6:
		var y := 44 + k2 * 6
		var s2 := 1 if k2 % 2 == 0 else -1
		var reach := 17 - k2 * 2
		var tip := Vector3(x + 1 + s2 * reach, y + 7, z + (k2 % 3 - 1) * 5)
		rod(Vector3(x + 1, y, z), tip, 0.9, &"oak")
		for j in 2:
			var p := Vector3(x + 1, y, z).lerp(tip, 0.55 + 0.42 * float(j))
			var c: Array = hue[(k2 + j * 2) % 6]
			bit(int(p.x) - 1, int(p.y) - 9 - (k2 * 5 + j * 3) % 5, int(p.z), int(p.x) + 2, int(p.y), int(p.z) + 1, c[0], c[1])


## The clan's war horn, stood up over the gate: a boar's head on a long neck of bronze. Blown for a foe, and once for a guest.
func _boar_horn(x: int, y: int, z: int) -> void:
	for k in 4:
		bit(x - 9 + k * 2, y + k * 4, z - 9 + k * 2, x + 9 - k * 2, y + k * 4 + 3, z + 9 - k * 2, &"drystone", k)
	_cast(Vector3(x, y + 12, z), Vector3(x, y + 54, z), 2.0, 0)
	for r: int in [22, 38, 50]:
		_cast(Vector3(x, y + r, z), Vector3(x, y + r + 1, z), 3.0, 2)
	_cast(Vector3(x, y + 54, z), Vector3(x, y + 64, z + 4), 2.8, 0)
	_cast(Vector3(x, y + 64, z + 4), Vector3(x, y + 65, z + 14), 4.4, 0)        # the head
	_cast(Vector3(x, y + 66, z + 14), Vector3(x, y + 69, z + 27), 2.8, 0)       # its long snout, the jaw let down
	_cast(Vector3(x, y + 69, z + 27), Vector3(x, y + 70, z + 28), 3.2, 2)
	_cast(Vector3(x, y + 61, z + 12), Vector3(x, y + 58, z + 23), 1.7, 0)
	bit(x - 1, y + 62, z + 14, x + 1, y + 63, z + 22, &"rpaint", 0)
	for s: int in [-1, 1]:
		_cast(Vector3(x + s * 3, y + 68, z + 5), Vector3(x + s * 5, y + 71, z - 3), 1.4, 2)     # ears laid back
		bit(mini(x + s * 4, x + s * 5), y + 66, z + 12, maxi(x + s * 4, x + s * 5), y + 67, z + 13, &"rpaint", 1)
		bit(x + s * 3, y + 60, z + 21, x + s * 3, y + 69, z + 22, &"linen", 0)                    # tusks
	for q in 7:                                                          # the bristles down its neck
		bit(x, y + 46 + q * 3, z - 7 + q, x, y + 52 + q * 3, z + 1 + q, &"rpaint", q)


## A rod of one shade of bronze.
func _cast(a: Vector3, b: Vector3, r: float, i: int) -> void:
	var n := int(ceil(a.distance_to(b))) + 1
	var e := int(ceil(r))
	for k in n + 1:
		var p := a.lerp(b, float(k) / float(n))
		var px := int(round(p.x))
		var py := int(round(p.y))
		var pz := int(round(p.z))
		for y in range(-e, e + 1):
			for z in range(-e, e + 1):
				var q := r * r + 0.8 - float(y * y + z * z)
				if q >= 0.0:
					var hx := int(sqrt(q))
					bit(px - hx, py + y, pz + z, px + hx, py + y, pz + z, &"hay", i)


func _gate_clanfolk() -> void:
	# the passage: long, straight-sided, roofed with great slabs
	mass(44, -8, 14, w - 45, 65, 82, &"drystone", 3)
	_small_broch(27, 46, 27.0, 19.0, 100, 110, 142, PI * 0.35, 1, 6.0, 101)
	_small_broch(w - 28, 46, 27.0, 20.0, 80, 91, 113, PI * 0.65, -1, 6.0, 111)
	var z2 := 11
	for k in 5:
		var deep := 13 + int(_r(k, 1, 95) * 3.0)
		mass(cx - 42 - k % 2 * 3, 66, z2, cx + 41 + k % 3 * 2, 75 + k % 2, z2 + deep - 2, &"slab", k)
		z2 += deep
	mass(cx - 38, 67, 14, cx + 37, 76, 76, &"drystone", 3)
	for x in range(cx - 40, cx + 40, 13):
		mass(x, 77, 13, x + 11, 78, 42, &"slab", x)
		mass(x, 77, 44, x + 11, 78, 76, &"slab", x + 1)
	for k2 in 9:                                                     # slabs on edge toward the town
		_slab_up(cx - 38 + k2 * 8, 12, 18, 7, 76, 87 + int(_r(k2, 3, 96) * 7.0), 0.25, _dry(_r(k2, 4, 97)))
	# the front: two standing stones, and on them one three-cornered stone, the greatest they ever moved
	for s2: int in [-1, 1]:
		for y2 in range(-8, 66):
			var lean := (65 - y2) / 16
			var xa := cx + s2 * 29 - (1 if s2 < 0 else 0)
			var xb := cx + s2 * (41 + lean)
			mass(mini(xa, xb), y2, 77 - lean / 2, maxi(xa, xb), y2, 90 + lean / 2, &"stone", 1 if s2 < 0 else 0)
	for k3 in 45:
		var l := cx - 50 + int(float(k3) * 1.02) + (0 if k3 > 5 else 5 - k3)
		var r := cx + 49 - int(float(k3) * 0.98) - (0 if k3 > 4 else 4 - k3)
		mass(l, 66 + k3, 76 + k3 / 9, r, 66 + k3, 92 - k3 / 9, &"stone", 1)
	for iy in range(68, 104):                                       # rings pecked in it
		for ix in range(cx - 34, cx + 34):
			var q := Vector2(ix - cx, iy - 84).length()
			var q2 := minf(Vector2(ix - cx + 24, iy - 74).length(), Vector2(ix - cx - 24, iy - 74).length())
			if (q < 13.0 and int(q) % 4 == 0) or (q2 < 6.5 and int(q2) % 4 == 1):
				for iz in range(94, 80, -1):
					if filled(ix, iy, iz):
						shade(ix, iy, iz, &"pebble", 2)
						break
	_boar_horn(cx + 2, 78, 62)
	way(0, d - 1, &"stone", false)
	for s4: int in [-1, 1]:                                         # its sides, coursed
		var xs := cx - 29 if s4 < 0 else cx + 28
		cut(xs, 0, 14, xs, 64, 76)
		var y := 0
		var row := 0
		while y < 65:
			var z := 14 - int(_r(row, 2, 91) * 10.0)
			while z < 76:
				var long := 10 + int(_r(row, z + 50, 92) * 12.0)
				var st := _dry(_r(row, z + 50, 93 + s4))
				bit(xs, y, maxi(z, 14), xs, mini(y + 3, 64), mini(z + long - 2, 76), st[0], st[1])
				z += long
			y += 5
			row += 1
	for s3: int in [-1, 1]:                                         # the slots the hurdles are drawn into
		cut(cx - 58 if s3 < 0 else cx + 28, 1, 42, cx - 29 if s3 < 0 else cx + 57, 62, 51)
		bit(cx - 32 if s3 < 0 else cx + 28, 60, 39, cx - 29 if s3 < 0 else cx + 31, 65, 54, &"oak", 0)
	_rag_cairn(24, 108)
	# and across from it a flat stone with a bowl on it: the guest drinks first
	mass(w - 40, -4, 100, w - 36, 9, 112, &"drystone", 1)
	mass(w - 22, -4, 100, w - 18, 9, 112, &"drystone", 0)
	mass(w - 45, 10, 98, w - 14, 13, 114, &"slab", 2)
	drum(w - 31, 106, 14, 18, 0.0, 4.4, &"pot")
	cut(w - 33, 17, 104, w - 29, 18, 108)
	mass(w - 33, 17, 104, w - 29, 17, 108, &"linen", 0)
	watch = [[27, 101, 46], [w - 28, 81, 46], [cx - 20, 79, 40]]


## Two hurdles of stakes and wattle drawn out of the flanks, one behind the other where they meet.
func _shut_clanfolk() -> void:
	for s: int in [-1, 1]:
		var x0 := cx - 28 if s < 0 else cx - 3
		var x1 := cx + 2 if s < 0 else cx + 27
		var z := 44 if s < 0 else 48
		for x in range(x0, x1, 7):
			mass(x, 0, z, x + 2, 61, z + 2, &"oak", x)
		mass(x1 - 1, 0, z, x1, 61, z + 2, &"oak", 1)
		for row in range(0, 19):                                       # withies in and out of the stakes
			var k := 0
			for x2 in range(x0, x1, 7):
				var o := 2 if (row + k) % 2 == 0 else 0
				bit(x2, 2 + row * 3, z + o, mini(x2 + 6, x1), 4 + row * 3, z + o, &"shingle", int(_r(row, k, 121) * 9.0))
				k += 1
		for y: int in [8, 30, 52]:
			mass(x0, y, z + 3, x1, y + 3, z + 3, &"logwall", y)
	door = [cx, 1, 51, WAY * 2 - 6, 60]
	shut = {"how": "slide", "part": cx, "by": 29}


func _breach_clanfolk() -> void:
	_wall_clanfolk()
	cut(cx - 36, 84, 26, cx + 40, h - 1, 42)                       # the coping goes first
	breach(24, &"drystone", 10)
	# the fallen coping lies about, and the hurdle they tried to stop it with
	for k in 7:
		var x := cx + (34 + k * 4 if k % 2 == 0 else -36 - k * 3)
		var z := 54 + k * 5
		bit(x, 0, z, x + 12 - k % 3 * 2, 5 + k % 3, z + 6, DRY[k][0], DRY[k][1])
	for k2 in 5:
		rod(Vector3(cx + 33 + k2 * 5, 2, 66 + k2), Vector3(cx + 32 + k2 * 5, 35 - k2 * 2, 49), 1.3, &"oak")
	for k3 in 4:
		rod(Vector3(cx + 31, 8 + k3 * 6, 64 - k3 * 3), Vector3(cx + 56, 6 + k3 * 6, 67 - k3 * 3), 1.4, &"shingle")


# ------------------------------------------------------------------ forgefolk

const FIT: Array = [[&"basalt", 1], [&"basalt", 2], [&"flint", 1], [&"soot", 0], [&"slab", 3], [&"basalt", 2], [&"slab", 1], [&"soot", 1]]


## The shade of the fitted block at (along, y), or -1 in a joint. Blocks `bh` by `bl`, their beds stepped as they were cut to fit.
func _fit(along: int, y: int, bh: int, bl: int, salt: int) -> int:
	var row := floori(float(y + 8) / float(bh))
	var notch := func(rr: int) -> int:
		return rr * bh - 8 + (bh / 4 if _r(floori(float(along + rr * 7) / (float(bl) * 0.62)), rr, salt) > 0.58 else 0)
	if y < int(notch.call(row)):
		row -= 1
	if y == int(notch.call(row)):
		return -1
	var u := along + row * (bl / 2) + int(_r(row, 2, salt) * 9.0)
	var c := floori(float(u) / float(bl))
	var a := c * bl + int(_r(c, row, salt + 1) * float(bl) * 0.4)
	if u < a:
		c -= 1
	elif u == a:
		return -1
	return int(_r(c, row, salt + 2) * 0.999 * float(FIT.size()))


## An anvil's outline: foot, waist, head, by the height up it.
static func _anvil(y: int, high: int, foot: int, waist: int, head: int) -> int:
	var t := clampf(float(y) / float(high), 0.0, 1.0)
	if t < 0.42:
		return int(round(lerpf(float(foot), float(waist), sin(t / 0.42 * PI * 0.5))))
	return int(round(lerpf(float(waist), float(head), smoothstep(0.56, 0.9, t))))


## A solid of fitted blocks round (x, z): half widths f(y) and f(y) + dz, its corners cut by `c` of the half width.
func _fitted(x: int, z: int, y0: int, y1: int, f: Callable, dz: int, c: float, bh: int, bl: int, salt: int) -> void:
	for y in range(y0, y1 + 1):
		var hx: int = f.call(y)
		var hz := hx + dz
		var lim := hx + hz - int(c * float(hx))
		for iz in range(-hz, hz + 1):
			var xe := mini(hx, lim - absi(iz))
			var xi := mini(hx - 1, lim - 2 - absi(iz)) if absi(iz) < hz else -1
			if xi >= 0:
				bit(x - xi, y, z + iz, x + xi, y, z + iz, &"basalt", 0)
			for ix in range(xi + 1, xe + 1):
				for s: int in ([-1, 1] if ix > 0 else [1]):
					var al := s * ix + 400 if absi(iz) >= hz - 1 else iz + 700 + s * 90
					var b := _fit(al, y, bh, bl, salt)
					if b >= 0:
						bit(x + s * ix, y, z + iz, x + s * ix, y, z + iz, FIT[b][0], FIT[b][1])


## A vent stack: drawn in as it rises, iron round it, slits of fire under its lip, fire in its mouth.
func _stack(x: int, z: int, y0: int, y1: int, r: int, salt: int, thin := 3) -> void:
	var f := func(y: int) -> int: return r - (y - y0) * thin / (y1 - y0)
	_fitted(x, z, y0, y1, f, 0, 0.5, 9, 13, salt)
	var iron := func(y: int, tall: int, out: int) -> void:
		var q := int(f.call(y)) + out
		var lim := q * 2 - int(0.5 * float(q))
		for iz in range(-q, q + 1):
			var xe := mini(q, lim - absi(iz))
			bit(x - xe, y, z + iz, x + xe, y + tall - 1, z + iz, &"iron", 0)
	iron.call(y1 - 21, 3, 1)
	iron.call(y1 - 3, 4, 2)
	var q2 := int(f.call(y1)) - 3
	cut(x - q2, y1 - 3, z - q2, x + q2, y1, z + q2)
	bit(x - q2, y1 - 5, z - q2, x + q2, y1 - 3, z + q2, &"ember", 0)
	bit(x - 1, y1 - 3, z - q2, x + 1, y1 - 2, z + q2, &"ember", 1)
	var q3 := int(f.call(y1 - 12))
	for o: int in [-3, 1]:
		bit(x + o, y1 - 16, z - q3, x + o + 1, y1 - 7, z + q3, &"ember", 1)
		bit(x - q3, y1 - 16, z + o, x + q3, y1 - 7, z + o + 1, &"ember", 1)


## The outermost voxel at (x, y), looked for from the field.
func _front(x: int, y: int) -> int:
	for z in range(d - 1, -1, -1):
		if filled(x, y, z):
			return z
	return -1


## A fire mouth in a face: an arched hole with embers behind bars, soot over it, ash under it.
func _mouth(x: int, y: int, half: int, tall: int, ash := true) -> void:
	var zf := _front(x, y + tall / 2)
	for k in range(4, 26):                                            # soot first, so that it takes the face as it stands
		for ix in range(x - half + k / 5, x + half - k / 5 + 1):
			if _r(ix / 2, 3, x) * 26.0 > float(k) * 0.9:
				var zs := _front(ix, y + tall + k)
				if zs >= 0 and zs < zf + 9:
					shade(ix, y + tall + k, zs, &"char", 1)
	for ix2 in range(-half - 3, half + 4):
		var top := tall - int(float(ix2 * ix2) / float(half) * 0.45)
		for iy in range(-3, top + 4):
			if absi(ix2) <= half and iy >= 0 and iy <= top:
				cut(x + ix2, y + iy, zf - 5, x + ix2, y + iy, d - 1 if iy > 1 else zf + 3)
				bit(x + ix2, y + iy, zf - 7, x + ix2, y + iy, zf - 5, &"ember", 0 if iy < top * 2 / 3 else 1)
			else:
				bit(x + ix2, y + iy, zf - 5, x + ix2, y + iy, zf + 1, &"slab", 1)
	for b in range(x - half + 2, x + half, 4):
		bit(b, y, zf - 2, b, y + tall, zf - 1, &"iron", 0)
	if ash:
		for k2 in 4:
			bit(x - 10 + k2 * 2, -2, d - 10, x + 9 - k2 * 3, k2, d - 2 - k2, &"ash", k2)


func _wall_forgefolk() -> void:
	var fo := func(y: int) -> int: return _anvil(y, 84, 50, 42, 53)
	for y in range(-8, 85):
		var zf: int = fo.call(y)
		mass(0, y, 6 if y < 70 else 37, w - 1, y, zf - 1, &"basalt", 0)
		for x in w:
			var b := _fit(x, y, 21, 31, 5)
			if b >= 0:
				mass(x, y, zf, x, y, zf, FIT[b][0], FIT[b][1])
			var b2 := _fit(x, y, 17, 27, 9)
			if b2 >= 0:
				mass(x, y, 6 if y < 70 else 37, x, y, 6 if y < 70 else 37, FIT[b2][0], FIT[b2][1])
	for x2 in range(0, w, 16):                                      # the walk's flags; the breast's coping, a loop at every joint of it
		mass(x2, 69, 5, x2 + 14, 70, 36, &"slab", x2 / 16)
	for x3: int in [-12, 52, 116]:
		bit(x3, 85, 36, x3 + 56, 90, 55, &"slab", 1)
	for x4: int in [48, 112]:
		cut(x4 - 3, 78, 30, x4 + 3, 91, d - 1)
	var up := int(_r(sd % 17, 3, 3) * 5.0)
	_stack(16, 43, 60, 138 + up, 12, 13)
	_stack(80, 43, 60, 113 + up, 9, 14, 2)
	for x5 in range(-2, w, 32):                                     # iron ribs that hold the head on the foot
		for y2 in range(-6, 85):
			var z: int = fo.call(y2)
			bit(x5, y2, z - 1, x5 + 3, y2, z + 2, &"iron", 0)
		for y3 in range(4, 84, 13):
			var z2: int = fo.call(y3)
			bit(x5 + 1, y3, z2 + 3, x5 + 2, y3 + 1, z2 + 3, &"iron", 1)
		bit(x5 - 1, -4, 48, x5 + 4, 5, 54, &"iron", 1)
	_mouth(16, 30, 6, 15)
	_mouth(80, 30, 5, 12, false)
	# a cracked block plated over; a stoker's heap of coal and his shovel on the walk
	var zp: int = _front(110, 12)
	mass(102, 6, zp - 1, 121, 19, zp + 2, &"iron", 1)
	for p: int in [104, 111, 118]:
		mass(p, 8, zp + 3, p + 1, 9, zp + 3, &"iron", 0)
		mass(p, 16, zp + 3, p + 1, 17, zp + 3, &"iron", 0)
	for k in 4:
		mass(74 + k, 71, 26 + k, 88 - k * 2, 73 + k * 2, 36, &"char", k)
	rod(Vector3(92, 71, 28), Vector3(90, 90, 36), 0.9, &"oak")
	mass(90, 71, 25, 94, 76, 27, &"iron", 0)
	watch = [[48, 71, 20]]
	door = [cx, 1, 50, 12, 30]


## The breast round a platform: what stands over `y` within the outer five is kept.
func _hollow(x: int, z: int, hx: int, hz: int, y: int, y1: int, c: int) -> void:
	for iz in range(-hz, hz + 1):
		var xe := mini(hx, hx + hz - c - absi(iz))
		if xe >= 0:
			cut(x - xe, y, z + iz, x + xe, y1, z + iz)
			bit(x - xe, y - 1, z + iz, x + xe, y - 1, z + iz, &"slab", (iz + 40) / 13)


## A course of great slabs along the head of that breast.
func _coping(x: int, z: int, hx: int, hz: int, y: int, c: int) -> void:
	for iz in range(-hz, hz + 1):
		for ix in range(-hx, hx + 1):
			var in_lot := absi(ix) + absi(iz) <= hx + hz - c
			var over := absi(ix) <= hx - 8 and absi(iz) <= hz - 8 and absi(ix) + absi(iz) <= hx + hz - c - 11
			var a := (atan2(float(iz), float(ix)) + PI) / TAU * 12.0
			if in_lot and not over and fposmod(a, 1.0) > 0.03:
				bit(x + ix, y, z + iz, x + ix, y + 3, z + iz, &"slab", int(a) % 3)


func _tower_forgefolk() -> void:
	# a furnace eight-sided, cut like the wall
	var f := func(y: int) -> int: return _anvil(y, 108, 43, 34, 44)
	_fitted(cx, cz, -8, 118, f, 0, 0.586, 21, 29, 21)
	_hollow(cx, cz, 37, 37, 106, 120, 22)
	_coping(cx, cz, 45, 45, 119, 26)
	for y: int in [34, 60]:                                             # iron hoops
		var q := int(f.call(y)) + 2
		for iz in range(-q, q + 1):
			var xe := mini(q, q * 2 - int(0.586 * float(q)) - absi(iz))
			bit(cx - xe, y, cz + iz, cx + xe, y + 4, cz + iz, &"iron", 0)
	for s: int in [-1, 1]:                                               # ribs on its four faces
		for y2 in range(-6, 119):
			var hf: int = f.call(y2)
			for o: int in [-13, 13]:
				bit(cx + o - 2, y2, cz + s * hf - 2, cx + o + 1, y2, cz + s * hf + 2, &"iron", 0)
				bit(cx + s * hf - 2, y2, cz + o - 2, cx + s * hf + 2, y2, cz + o + 1, &"iron", 0)
	_stack(cx - 13, cz - 11, 90, 188, 17, 23, 6)                       # its great vent, and two lesser ones leaning on it
	_stack(cx + 14, cz - 17, 90, 152, 11, 24, 3)
	_stack(cx - 25, cz + 15, 90, 134, 8, 25, 2)
	_mouth(cx, 2, 9, 24, false)
	_mouth(cx, 72, 5, 10, false)
	for k in 5:                                                         # ash raked out of it
		bit(cx - 13 + k * 2, -2, d - 9 - k, cx + 12 - k * 3, k / 2 + 1, d - 3 - k, &"ash", k)
	watch = [[cx + 12, 106, cz + 16]]
	door = [cx, 1, cz + 43, 12, 30]


## Great squared stones one on another, a joint between.
func _piled(x0: int, x1: int, z0: int, z1: int, y0: int, y1: int, bh: int, salt: int) -> void:
	mass(x0 + 1, y0, z0 + 1, x1 - 1, y1, z1 - 1, &"basalt", 0)
	var y := y0
	var row := 0
	while y <= y1:
		var z := z0
		while z <= z1:
			var long := 18 + int(_r(row, z, salt) * 14.0)
			if z1 - z - long < 10:
				long = z1 - z + 2
			var b := int(_r(row, z, salt + 1) * 7.99)
			mass(x0, y, z, x1, mini(y + bh - 2, y1), mini(z + long - 2, z1), FIT[b][0], FIT[b][1])
			z += long
		y += bh
		row += 1


## A pillar of names: a hold's dead, a line each; one of them struck out.
func _name_pillar(x: int, z: int, high: int, struck: int) -> void:
	mass(x - 9, -6, z - 9, x + 9, 4, z + 9, &"basalt", 1)
	mass(x - 6, 5, z - 6, x + 6, high, z + 6, &"slab", 3)
	mass(x - 8, high + 1, z - 8, x + 8, high + 5, z + 8, &"basalt", 2)
	drum(x, z, high + 6, high + 9, 0.0, 6.0, &"iron")
	drum(x, z, high + 10, high + 11, 0.0, 4.4, &"ember")
	for k in (high - 14) / 5:
		var y := 9 + k * 5
		if k == struck:
			cut(x - 4, y - 1, z + 6, x + 4, y + 3, z + 6)
			continue
		var u := x - 4
		while u <= x + 3:
			var long := 1 + int(_r(k, u, x) * 3.0)
			mass(u, y, z + 6, mini(u + long - 1, x + 4), y + int(_r(k, u, 5) * 2.9), z + 6, &"ochre", 0)
			u += long + 1


func _gate_forgefolk() -> void:
	var f := func(y: int) -> int: return _anvil(y, 98, 26, 21, 26)
	for x: int in [27, w - 28]:                                      # two anvils
		_fitted(x, 52, -8, 110, f, 8, 0.3, 21, 27, 31 + x)
		_hollow(x, 52, 20, 28, 97, 112, 6)
		_coping(x, 52, 27, 35, 111, 8)
		for y in range(-6, 111):
			var hz := int(f.call(y)) + 8
			for o: int in [-9, 9]:
				bit(x + o - 2, y, 52 + hz - 1, x + o + 1, y, 52 + hz + 2, &"iron", 0)
	# the way between: its sides, its roof, the walk over it
	_piled(44, cx - 29, 26, 84, -8, 65, 19, 41)
	_piled(cx + 28, w - 45, 26, 84, -8, 65, 19, 43)
	mass(44, 66, 26, w - 45, 76, 70, &"slab", 3)
	for x2 in range(44, w - 45, 16):
		mass(x2, 77, 24, mini(x2 + 14, w - 45), 78, 58, &"slab", x2)
		mass(x2, 79, 24, mini(x2 + 14, w - 45), 90, 28, &"basalt", x2 / 16)
	# the drop hammer: two stacks for its guides, a wall behind, a beam across with the wheels
	mass(cx - 34, 66, 59, cx + 33, 152, 69, &"basalt", 1)
	for y3 in range(66, 153):
		for ix in range(cx - 31, cx + 31):
			var b := _fit(ix, y3, 17, 23, 47)
			if b >= 0:
				mass(ix, y3, 70, ix, y3, 70, FIT[b][0], FIT[b][1])
				mass(ix, y3, 58, ix, y3, 58, FIT[b][0], FIT[b][1])
	_stack(cx - 39, 67, 60, 180, 12, 51, 3)
	_stack(cx + 38, 67, 60, 180, 12, 53, 3)
	cut(cx - 32, 0, 71, cx + 31, 153, 79)                             # the slot the slab runs in
	mass(cx - 36, 153, 60, cx + 35, 162, 80, &"iron", 0)
	mass(cx - 36, 163, 63, cx + 35, 165, 77, &"slab", 3)
	for s: int in [-1, 1]:                                              # wheels and chains: the chain hangs down to where the slab stops
		var xw := cx + s * 17
		for iy in range(-9, 10):
			for iz in range(-9, 10):
				var q := Vector2(iy, iz).length()
				if q <= 9.0:
					bit(xw - 2, 157 + iy, 75 + iz, xw + 2, 157 + iy, 75 + iz, &"iron", 1)
		for k in range(66, 153, 4):
			bit(xw - 1, k, 74, xw + 1, k + 2, 75, &"iron", 1)
			bit(xw, k + 3, 74, xw, k + 3, 75, &"iron", 1)
	# on the wall behind it the hold's fire sign: bare while the gate is shut, so the road knows it from afar
	for iy2 in range(0, 40):
		var hw := 0
		if iy2 < 6:
			hw = 15
		elif iy2 < 16:
			hw = 7
		elif iy2 < 26:
			hw = 11 + (iy2 - 16)
		for ix2 in range(-hw, hw + 1 if hw > 0 else 0):
			mass(cx + ix2, 98 + iy2, 70, cx + ix2, 98 + iy2, 70, &"ember", 0 if iy2 > 7 else 1)
	# the front: pillars, and one stone across them
	for s2: int in [-1, 1]:
		var xp := cx + s2 * 37 - (1 if s2 < 0 else 0)
		mass(xp - 9, -8, 82, xp + 8, 5, 100, &"basalt", 1)
		for y4 in range(6, 60):
			var hh := 7 - y4 / 30
			mass(xp - hh, y4, 91 - hh, xp + hh, y4, 91 + hh, &"slab", 3 if s2 < 0 else 1)
		mass(xp - 8, 58, 83, xp + 8, 65, 99, &"basalt", 2)
		mass(xp - 8, 22, 83, xp + 8, 25, 99, &"iron", 0)
	mass(32, 66, 81, w - 33, 82, 100, &"slab", 3)
	mass(29, 83, 80, w - 30, 87, 102, &"basalt", 2)
	for x3 in range(40, w - 44, 11):                                    # maker's marks, one to a craft
		var m := int(_r(x3, 3, 57) * 4.0)
		mass(x3, 71, 101, x3 + 1, 78, 101, &"ochre", 0)
		mass(x3, 71 + m * 2, 101, x3 + 5, 72 + m * 2, 101, &"ochre", 0)
		if m % 2 == 0:
			mass(x3 + 4, 71 + m * 2, 101, x3 + 5, 78, 101, &"ochre", 0)
	way(0, d - 1, &"slab", false)
	cut(cx - 32, 0, 71, cx + 31, 65, 79)
	# the greeting: a guests' hearth in the one anvil, a warm bench before it; the names of the dead either side of the road
	_mouth(w - 19, 4, 7, 20, false)
	mass(w - 33, -4, 96, w - 5, 5, 104, &"basalt", 2)
	mass(w - 34, 6, 95, w - 4, 8, 105, &"slab", 1)
	_mouth(18, 52, 4, 12, false)
	_name_pillar(36, 116, 58, 6)
	_name_pillar(w - 37, 116, 58, -1)
	watch = [[18, 97, 50], [w - 19, 97, 50], [cx, 79, 44]]


## One slab of iron, ribbed and riveted, let go from its frame.
func _shut_forgefolk() -> void:
	mass(cx - 31, 0, 73, cx + 30, 66, 76, &"iron", 0)
	for y: int in [0, 21, 42, 62]:
		mass(cx - 31, y, 72, cx + 30, y + 4, 77, &"iron", 1)
		for x in range(cx - 27, cx + 29, 9):
			mass(x, y + 1, 78, x + 1, y + 2, 78, &"slab", 0)
	for x2: int in [cx - 31, cx - 2, cx + 27]:
		mass(x2, 0, 72, x2 + 3, 66, 77, &"iron", 1)
	for s: int in [-1, 1]:                                               # the hammer, inlaid each side of the middle rib
		var xh := cx + s * 16
		mass(xh - 1, 26, 77, xh + 1, 36, 77, &"ochre", 0)
		mass(xh - 6, 34, 77, xh + 6, 39, 77, &"ochre", 0)
	door = [cx, 1, 77, WAY * 2 - 6, 60]
	shut = {"how": "lift", "by": 85}


func _breach_forgefolk() -> void:
	_wall_forgefolk()
	breach(28, &"slab", 10)
	# the stack that stood here lies down the slope, still alight
	var at := Vector3(cx + 40, 9, 62)
	for k in 4:
		var r := 9 - k
		var c := at + Vector3(k * 2, -k, k * 9)
		bit(int(c.x) - r, 0, int(c.z) - 4, int(c.x) + r, int(c.y) + r - 3, int(c.z) + 3, FIT[k][0], FIT[k][1])
		bit(int(c.x) - r + 3, 2, int(c.z) + 4, int(c.x) + r - 3, int(c.y) + r - 6, int(c.z) + 4, &"ember", k % 2)
	for k2 in 9:
		var x := cx - 48 + int(_r(k2, 3, 131) * 22.0)
		var z := 54 + int(_r(k2, 4, 131) * 34.0)
		bit(x, 0, z, x + 3 + k2 % 3, 5 + k2 % 4, z + 4, &"ember" if k2 % 3 == 0 else &"char", k2)
	rod(Vector3(cx - 36, 0, 52), Vector3(cx - 33, 30, 60), 1.8, &"iron")      # ribs torn loose
	rod(Vector3(cx - 33, 30, 60), Vector3(cx - 30, 40, 72), 1.8, &"iron")
