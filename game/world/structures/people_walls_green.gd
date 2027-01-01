extends PeopleWalls
## Town walls of the two peoples of the wet and the wood (the strokes, the pieces and their rules: people_walls.gd).
##   fenfolk     tarred piles with white heads leaning out of the mud, a wattle breast between them, small steep reed roofs on legs;
##               the gate a sluice: its door hangs from two sweep beams crossed against the sky
##   hedgefolk   a laid hedge as thick as a house, rising and dipping, crooked clipped trees grown into it;
##               the gate a round hole between two bent oaks, a hare and a cat clipped over it

const PIECES := {
	&"wall_fenfolk": Vector3i(128, 124, 80), &"gate_fenfolk": Vector3i(168, 196, 128), &"tower_fenfolk": Vector3i(96, 236, 96), &"shut_fenfolk": Vector3i(168, 196, 128), &"breach_fenfolk": Vector3i(128, 124, 104),
	&"wall_hedgefolk": Vector3i(128, 136, 72), &"gate_hedgefolk": Vector3i(168, 200, 112), &"tower_hedgefolk": Vector3i(96, 226, 96), &"shut_hedgefolk": Vector3i(168, 200, 112), &"breach_hedgefolk": Vector3i(128, 136, 96),
}
const DECK := 52                       # the fen walk: his feet
const BANK := 40                       # the walk behind the hedge
const EYE := 38                        # half the round way through the hedge, its middle EYE_Y over the road
const EYE_Y := 29

var _broken := false                   # the wall is drawn to be broken: nothing tall over the gap


# ------------------------------------------------------------------ strokes

## A box of one shade that may lie half outside the lot.
func bar(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName, i := 0) -> void:
	if x1 < 0 or z1 < 0 or x0 >= w or z0 >= d or y0 >= h or x1 < x0 or y1 < y0 or z1 < z0:
		return
	mass(x0, maxi(y0, -Y0), z0, x1, mini(y1, h), z1, g, i)


## A round timber of one shade from a to b, r1 thick at its far end.
func beam(a: Vector3, b: Vector3, r: float, g: StringName, i := 0, r1 := -1.0) -> void:
	var v := b - a
	var ax := v.abs().max_axis_index()
	var n := maxi(int(ceil(absf(v[ax]))), 1)
	for k in n + 1:
		var t := float(k) / float(n)
		var c := Vector3i(a.lerp(b, t).round())
		var q := (r if r1 < 0.0 else lerpf(r, r1, t)) + 0.35
		if q < 2.3:                                                   # thin ones are square: flat sides, few triangles
			var o := 0 if q < 1.3 else 1
			bar(c.x - o, c.y - o, c.z - o, c.x + maxi(o, 1), c.y + maxi(o, 1), c.z + maxi(o, 1), g, i)
			continue
		var m := int(q)
		for u in range(-m, m + 1):
			var s := int(sqrt(q * q - float(u * u)))
			if ax == 1:
				bar(c.x - s, c.y, c.z + u, c.x + s, c.y, c.z + u, g, i)
			elif ax == 0:
				bar(c.x, c.y - s, c.z + u, c.x, c.y + s, c.z + u, g, i)
			else:
				bar(c.x - s, c.y + u, c.z, c.x + s, c.y + u, c.z, g, i)


## A line of timbers through the points.
func bough(pts: Array, r0: float, r1: float, g: StringName, i := 0) -> void:
	for k in pts.size() - 1:
		var n := float(pts.size() - 1)
		beam(pts[k], pts[k + 1], lerpf(r0, r1, float(k) / n), g, i, lerpf(r0, r1, float(k + 1) / n))


func ball(x: float, y: float, z: float, rx: float, ry: float, rz: float, g: StringName, i := 0) -> void:
	if g == &"leaf" and minf(rx, rz) >= 5.0:                          # leaf grows in tufts two thick
		var at := Vector3i(int(x) / 2 * 2, int(y) / 2 * 2, int(z) / 2 * 2)
		for dy in range(-int(ry * 0.5) - 1, int(ry * 0.5) + 1):
			for dz in range(-int(rz * 0.5) - 1, int(rz * 0.5) + 1):
				var q := 1.0 - pow(float(dy * 2 + 1) / (ry + 0.6), 2.0) - pow(float(dz * 2 + 1) / (rz + 0.6), 2.0)
				if q > 0.0:
					var s := int(sqrt(q) * (rx + 0.6) * 0.5 + 0.5) * 2
					bar(at.x - s, at.y + dy * 2, at.z + dz * 2, at.x + s - 1, at.y + dy * 2 + 1, at.z + dz * 2 + 1, g, i)
		return
	for dy2 in range(-int(ry), int(ry) + 1):
		for dz2 in range(-int(rz), int(rz) + 1):
			var q2 := 1.0 - pow(float(dy2) / (ry + 0.35), 2.0) - pow(float(dz2) / (rz + 0.35), 2.0)
			if q2 > 0.0:
				var s2 := int(sqrt(q2) * (rx + 0.35))
				bar(int(x) - s2, int(y) + dy2, int(z) + dz2, int(x) + s2, int(y) + dy2, int(z) + dz2, g, i)


## A round of one shade, solid.
func slab(x: int, z: int, y0: int, y1: int, r: float, g: StringName, i := 0) -> void:
	for dz in range(-int(r), int(r) + 1):
		var s := int(sqrt(r * r - float(dz * dz)))
		bar(x - s, y0, z + dz, x + s, y1, z + dz, g, i)


## A disc standing upright, its face to the road.
func disc(x: int, y: int, z0: int, z1: int, r0: float, r1: float, g: StringName, i := 0) -> void:
	for dy in range(-int(r1), int(r1) + 1):
		for dx in range(-int(r1), int(r1) + 1):
			var q := sqrt(float(dx * dx + dy * dy))
			if q <= r1 + 0.3 and q >= r0 and y + dy >= -4:
				bar(x + dx, y + dy, z0, x + dx, y + dy, z1, g, i)


## Woven withies along x: before one stake, behind the next. out: the side the weave shows on.
func wattle(x0: int, x1: int, z: int, y0: int, y1: int, out := 1) -> void:
	for y in range(y0, y1, 4):
		var row := (y - y0) / 4
		for x in range(x0 - posmod(x0, 16), x1 + 1, 16):
			var i := int(VoxelVolume.hash3(row, x / 64, 6) * 97.0)
			var top := mini(y + 3, y1 - 1)
			bar(maxi(x, x0), y, z, mini(x + 15, x1), top, z + 1, &"daub", i)
			if posmod(x / 16 + row, 2) == 0:
				var o := z + 2 if out > 0 else z - 1
				bar(maxi(x + 2, x0), y, o, mini(x + 13, x1), top, o, &"daub", i)


## The same round a drum, n stakes in it.
func wattle_round(x: int, z: int, r: float, y0: int, y1: int, n: int, g := &"daub") -> void:
	for iz in range(z - int(r) - 2, z + int(r) + 3):
		for ix in range(x - int(r) - 2, x + int(r) + 3):
			var q := Vector2(ix - x, iz - z).length()
			if q > r + 1.2 or q < r - 2.4:
				continue
			var s := int((atan2(float(iz - z), float(ix - x)) + PI) / TAU * float(n) * 0.999)
			for y in range(y0, y1, 4):
				var row := (y - y0) / 4
				if q <= r + float(posmod(s + row, 2)) * 1.2:
					bar(ix, y, iz, ix, mini(y + 3, y1 - 1), iz, g, int(VoxelVolume.hash3(row, s / 4, 6) * 97.0))


# ------------------------------------------------------------------ fenfolk

## A steep reed roof, hipped or round, swept out at the eaves, laid in courses; a straw ridge pegged with crossed sticks.
func _reeds_over(x: int, z: int, hx: int, hz: int, eave: int, rise: int, turn := false) -> void:
	var m := float(mini(hx, hz))
	for iz in range(-hz, hz + 1):
		for ix in range(-hx, hx + 1):
			var e := minf(float(hx - absi(ix)), float(hz - absi(iz)))
			if turn:
				e = m - Vector2(ix, iz).length()
			elif absi(ix) + absi(iz) > hx + hz - 5:
				continue                                              # corners rounded off
			if e < 0.0:
				continue
			var row := int(e / 4.0)
			e = float(int(e) / 2 * 2)                                   # laid two thick; flat under, over the watchman's head
			var top := eave + int(float(rise) * pow(minf((e + 1.0) / m, 1.0), 1.35))
			var low := mini(eave + int(float(rise) * pow(maxf(e - 1.0, 0.0) / m, 1.35)) - 1, eave + 3)
			var along := (atan2(float(iz), float(ix)) + PI) * 3.0 if turn else (float(ix + 99) if hx - absi(ix) > hz - absi(iz) else float(iz + 99)) / 9.0
			bar(x + ix, mini(top - 5, low), z + iz, x + ix, top, z + iz, &"reedthatch", int(VoxelVolume.hash3(row, int(along), 5) * 97.0))
	var half := maxi(hx - hz, 0) + 3
	var y := eave + rise
	bar(x - half, y - 2, z - 2, x + half, y + 2, z + 2, &"straw", 1)
	for k: int in ([-half + 2, half - 2] if half > 5 else [0]):
		for s: int in [-1, 1]:
			beam(Vector3(x + k - s * 5, y - 5, z), Vector3(x + k + s * 6, y + 10, z), 0.8, &"doak", 0)


## A pile: tar to the head, the head limed white so a boat finds it at night.
func _pile(a: Vector3, b: Vector3, r: float, i := 0) -> void:
	var t := 1.0 - 6.0 / a.distance_to(b)
	beam(a, a.lerp(b, t), r, &"doak", i)
	beam(a.lerp(b, t), b, r, &"whitewash", 0)


## Three piles leaning on one another, bound with rope: what a boat is tied to.
func _dolphin(x: int, z: int, top: int) -> void:
	_pile(Vector3(x - 13, -8, z + 4), Vector3(x + 5, top - 9, z), 3.0, 0)
	_pile(Vector3(x + 13, -8, z + 5), Vector3(x - 6, top - 16, z + 1), 3.0, 1)
	_pile(Vector3(x + 2, -8, z - 9), Vector3(x - 1, top, z + 1), 3.0, 2)
	for y in range(top - 32, top - 24):
		ball(x, y, z, 7.0, 0.0, 6.0, &"ligger")


## An eel trap, a long bottle of withies, hung by its tail.
func _trap(x: int, z: int, y1: int, long := 24) -> void:
	for k in long:
		var left := long - 1 - k
		var r := minf(1.2 + float(k) * 0.45, 3.4)                      # a bottle: tail, belly, neck, lip
		if left < 6:
			r = 2.0 if left > 1 else 3.6
		ball(x, y1 - k, z, r, 0.0, r, &"freshoak" if posmod(k, 6) == 5 else &"ligger", 1)
	ball(x, y1 - long + 1, z, 2.2, 0.0, 2.2, &"char", 0)
	bar(x, y1, z, x, y1 + 3, z, &"ligger")


## A lantern on a crooked pole, a scrap of reed roof over it. s: the side its arm goes.
func _lantern(x: int, z: int, top: int, s: int) -> void:
	bough([Vector3(x, -8, z), Vector3(x - s * 3, top * 0.5, z), Vector3(x, top, z)], 1.8, 1.4, &"doak", 0)
	beam(Vector3(x - s * 3, top - 3, z), Vector3(x + s * 13, top + 3, z), 1.0, &"doak", 1)
	beam(Vector3(x - s * 1, top - 14, z), Vector3(x + s * 8, top, z), 0.8, &"doak", 1)
	var lx := x + s * 11
	bar(lx, top - 6, z, lx, top + 2, z, &"ligger")
	for k in 6:
		bar(lx - 6 + k, top - 9 + k, z - 6 + k, lx + 6 - k, top - 8 + k, z + 6 - k, &"reedthatch", k / 2)
	bar(lx - 3, top - 18, z - 3, lx + 3, top - 9, z + 3, &"pane", 0)
	for a: int in [-3, 3]:
		for b: int in [-3, 3]:
			bar(lx + a, top - 19, z + b, lx + a, top - 9, z + b, &"doak", 0)
	bar(lx - 3, top - 20, z - 3, lx + 3, top - 19, z + 3, &"doak", 0)


## Reeds and bulrush in stands along the mud.
func _reed_bed(x0: int, x1: int, z0: int, z1: int, stands: int) -> void:
	for s in stands:
		var sx := x0 + int(VoxelVolume.hash3(s, x0, 31) * float(x1 - x0))
		var sz := z0 + int(VoxelVolume.hash3(s, x0, 32) * float(z1 - z0))
		for k in 7:
			var x := clampi(sx + int(VoxelVolume.hash3(s, k, 33) * 10.0) - 5, x0, x1)
			var z := clampi(sz + int(VoxelVolume.hash3(s, k, 34) * 8.0) - 4, z0, z1)
			var top := 9 + int(VoxelVolume.hash3(s, k, 35) * 17.0)
			bar(x, -2, z, x, top, z, &"reed", k)
			if k % 3 == 0:
				bar(x, top - 4, z, x + 1, top, z, &"bark", 2)


## The low dyke: clay under sods, its wet foot held by stakes and bundles.
func _dyke(x0: int, x1: int, c: int) -> void:
	for z in range(c - 32, c + 34):
		var up := 11
		if z < c - 26:
			up = 11 - (c - 26 - z) * 2
		elif z > c + 8:
			up = 11 - (z - c - 8) * 11 / 48 * 2
		if up < 0:
			continue
		bar(x0, -8, z, x1, up - 1, z, &"mud", 1)
		var g: StringName = &"turf" if z < c + 14 else &"mud"
		for x in range(x0 - posmod(x0, 16), x1 + 1, 16):
			bar(maxi(x, x0), up - 1, z, mini(x + 15, x1), up, z, g, int(VoxelVolume.hash3(x, z / 5, 8) * 97.0))
	for x2 in range(x0 - posmod(x0, 16) + 4, x1, 16):
		beam(Vector3(x2, -8, c + 25), Vector3(x2 + 1, 9 + posmod(x2 / 16, 3), c + 25), 1.2, &"doak", x2 / 16)
	for k in 3:
		beam(Vector3(x0, 1 + k * 2, c + 23 - k), Vector3(x1, 1 + k * 2, c + 23 - k), 1.2, &"logwall", k)


## Walk, breast and piles from x0 to x1, the breast's face at c.
func _fen_run(x0: int, x1: int, c: int) -> void:
	_dyke(x0, x1, c)
	wattle(x0, x1, c, 9, DECK + 14)
	for x in range(x0 - posmod(x0, 8) + 4, x1 + 1, 8):               # its stakes, no two of a height
		bar(x, 6, c + 1, x + 1, DECK + 14 + int(VoxelVolume.hash3(x, 5, 41) * 7.0), c + 2, &"logwall", x)
	for x2 in range(x0 - posmod(x0, 7), x1 + 1, 7):
		bar(maxi(x2, x0), DECK - 2, c - 25, mini(x2 + 5, x1), DECK - 1, c, &"plank", x2)
	bar(x0, DECK - 4, c - 23, x1, DECK - 3, c - 21, &"doak", 0)
	bar(x0, DECK - 4, c - 3, x1, DECK - 3, c - 1, &"doak", 0)
	bar(x0, DECK + 14, c - 24, x1, DECK + 15, c - 23, &"doak", 1)
	for x3 in range(x0 - posmod(x0, 32) + 16, x1 + 1, 32):
		if x3 - 6 < x0 and x0 > 0:
			continue
		beam(Vector3(x3 - 3, -8, c - 24), Vector3(x3, DECK + 15, c - 23), 1.7, &"doak", x3 / 32)
		beam(Vector3(x3, 12, c - 22), Vector3(x3, DECK - 4, c - 3), 1.2, &"doak", 1)


func _wall_fenfolk() -> void:
	var c := 40
	_fen_run(0, w - 1, c)
	# piles set in the wet lean in against the breast, each its own way
	for k in 5:
		var x := 10 + k * 26
		if _broken and absi(x - cx) < 46:
			continue
		var lean := int(VoxelVolume.hash3(k, 3, 43) * 17.0) - 8
		_pile(Vector3(x - lean, -8, c + 27), Vector3(x + lean, DECK + ([27, 18, 24, 18, 20][k] as int) + int(VoxelVolume.hash3(k, sd % 7, 44) * 7.0), c + 4), 2.6, k)
	_reed_bed(2, w - 4, c + 27, c + 37, 9)
	if not _broken:
		for r: Array in [[39, 24, 19, 80, 36], [101, 14, 14, 80, 21]]:       # the two roofs a watch keeps dry under
			var hx: int = r[1] - 5
			for sx: int in [-1, 1]:
				beam(Vector3(r[0] + sx * hx, DECK - 2, c - 1), Vector3(r[0] + sx * (hx - 2), int(r[3]) + 3, c - 2), 1.5, &"doak", 0)
				beam(Vector3(r[0] + sx * hx, DECK - 2, c - 23), Vector3(r[0] + sx * (hx - 2), int(r[3]) + 3, c - 20), 1.5, &"doak", 0)
			_reeds_over(r[0], c - 11, r[1], r[2], r[3], r[4])
		_dolphin(73, c + 25, 101)
		for t: int in [30, 48]:
			_trap(t, c + 6, DECK + 8)
		bar(26, DECK + 9, c + 2, 52, DECK + 10, c + 7, &"doak", 0)
		beam(Vector3(118, -8, c + 12), Vector3(114, 98, c + 9), 1.5, &"doak", 2)      # the drying pole
		beam(Vector3(106, 88, c + 9), Vector3(123, 91, c + 9), 1.0, &"doak", 1)
		_trap(108, c + 9, 84, 19)
		_trap(121, c + 9, 86, 17)
	watch = [[39, DECK, c - 12]]
	door = [cx, 1, c, 12, 30]


## A heron of bent withies, the towns' own bird. s: the way it looks.
func _heron(x: int, y: int, z: int, s: int) -> void:
	beam(Vector3(x, y - 6, z), Vector3(x, y + 9, z), 0.8, &"doak", 0)
	beam(Vector3(x - s * 9, y + 9, z), Vector3(x + s * 4, y + 14, z), 1.4, &"goak", 1, 3.0)
	bough([Vector3(x + s * 4, y + 14, z), Vector3(x + s * 8, y + 19, z), Vector3(x + s * 4, y + 24, z), Vector3(x + s * 7, y + 28, z)], 1.7, 1.2, &"whitewash", 0)
	beam(Vector3(x + s * 7, y + 28, z), Vector3(x + s * 17, y + 26, z), 1.0, &"ochre", 1, 0.7)
	beam(Vector3(x + s * 6, y + 29, z), Vector3(x - s * 2, y + 30, z), 0.8, &"doak", 0)


func _tower_fenfolk() -> void:
	slab(cx, cz, -8, 4, 34.0, &"mud")
	slab(cx, cz, 5, 7, 30.0, &"turf")
	wattle_round(cx, cz, 20.0, 4, 46, 12)
	slab(cx, cz, 43, 45, 18.0, &"doak")
	var y := 106
	for k in 6:                                                      # twelve piles, each leaning past its neighbour
		var a := TAU * (float(k) + 0.5) / 6.0
		for s: int in [-1, 1]:
			var b := a + float(s) * 1.95
			var r0 := 41.0 if s > 0 else 38.0
			beam(Vector3(cx + cos(a) * r0, -8, cz + sin(a) * r0), Vector3(cx + cos(b) * 36.0, y + 5, cz + sin(b) * 36.0), 2.4, &"doak", k)
	for y2: int in [47, 51, 55]:
		drum(cx, cz, y2, y2 + 2, 19.0, 26.0, &"ligger")
	for x in range(cx - 35, cx + 36, 7):                              # the floor, its breast
		var q := int(sqrt(maxf(35.0 * 35.0 - pow(maxf(absf(float(x - cx)), absf(float(x + 5 - cx))), 2.0), 0.0)))
		bar(x, y - 2, cz - q, x + 5, y - 1, cz + q, &"plank", x)
	bar(cx - 34, y - 5, cz - 14, cx + 34, y - 3, cz - 11, &"doak")
	bar(cx - 34, y - 5, cz + 11, cx + 34, y - 3, cz + 14, &"doak")
	wattle_round(cx, cz, 32.0, y, y + 15, 14)
	for k2 in 8:
		var a2 := TAU * float(k2) / 8.0
		var p := Vector2(cos(a2), sin(a2)) * 30.0
		beam(Vector3(cx + p.x, y - 2, cz + p.y), Vector3(cx + p.x * 0.96, y + 42, cz + p.y * 0.96), 1.6, &"doak", k2)
	_reeds_over(cx, cz, 44, 44, y + 33, 56, true)
	_heron(cx, y + 33 + 62, cz, 1 if sd % 2 == 0 else -1)
	for s2: int in [-1, 1]:                                            # traps hung to dry from the floor's edge
		_trap(cx + s2 * 13, cz + 36, y - 5, 18)
		bar(cx + s2 * 13 - 1, y - 2, cz + 30, cx + s2 * 13 + 1, y - 1, cz + 37, &"doak", 0)
	for q2 in 9:                                                       # a ladder up the town side
		bar(cx - 5, 52 + q2 * 6, cz - 29, cx + 5, 52 + q2 * 6, cz - 28, &"goak", 0)
	for s3: int in [-1, 1]:
		bar(cx + s3 * 5, 48, cz - 29, cx + s3 * 5, y - 1, cz - 28, &"goak", 1)
	_reed_bed(4, w - 6, cz + 36, d - 3, 6)
	watch = [[cx, y, cz]]
	door = [cx, 1, cz + 24, 12, 30]


func _gate_fenfolk() -> void:
	var c := 64
	for s: int in [-1, 1]:                                             # the wall's own make, up to the way
		var a := 0 if s < 0 else cx + WAY + 1
		_fen_run(a, a + cx - WAY - 2, c)
		var jx := cx + s * (WAY + 3)
		for z in range(c - 27, c + 32, 7):                              # tarred boards line the way
			bar(jx - 2, -6, z, jx + 2, 67, z + 5, &"doak", z / 7)
		for z2: int in [c + 3, c + 31]:                                  # the pair of great piles a sweep hangs between
			_pile(Vector3(cx + s * 34 + s * 3, -8, z2), Vector3(cx + s * 34, 134, z2), 4.0, 0)
		beam(Vector3(cx + s * 34, 114, c), Vector3(cx + s * 34, 114, c + 35), 2.0, &"goak", 0)
		bar(cx + s * 34 - 3, -6, c - 28, cx + s * 34 + 3, 88, c - 23, &"doak", 1)
	for z3: int in [c + 3, c + 31]:                                    # head beams, high and low
		bar(cx - 40, 121, z3 - 2, cx + 40, 126, z3 + 2, &"doak", 1)
		bar(cx - 38, 67, z3 - 2, cx + 38, 73, z3 + 2, &"doak", 0)
	for q in range(cx - 34, cx + 34, 12):
		bar(q, 69, c + 34, q + 6, 71, c + 34, &"whitewash", 0)
	# the walk over the way, its own small steps, and the roofs either side
	for x in range(cx - 34, cx + 34, 7):
		bar(x, 68, c - 25, x + 5, 69, c + 2, &"plank", x)
	bar(cx - 34, 82, c - 26, cx + 34, 83, c - 25, &"doak", 1)
	wattle(cx - 34, cx + 34, c, 70, 86)
	for s2: int in [-1, 1]:
		for k in 5:
			var ex := cx + s2 * (34 + k * 3)
			bar(mini(ex, ex + s2 * 2), DECK, c - 10, maxi(ex, ex + s2 * 2), 66 - k * 3, c - 1, &"plank", k)
	for r: Array in [[24, 23, 84, 46], [w - 23, 19, 82, 30]]:
		var hx: int = r[1] - 5
		for sx: int in [-1, 1]:
			for sz: int in [-24, -2]:
				beam(Vector3(r[0] + sx * hx, DECK - 2, c + sz), Vector3(r[0] + sx * (hx - 2), int(r[2]) + 3, c + sz), 1.6, &"doak", 0)
		_reeds_over(r[0], c - 13, r[1], 18, r[2], r[3])
	# the sweeps: each hangs on its own piles, a basket of stones on the short arm, and reaches over the way for the far corner of the door
	for s3: int in [-1, 1]:
		var zb := c + (10 if s3 < 0 else 24)
		var px := cx + s3 * 34
		beam(Vector3(px + s3 * 42, 72, zb), Vector3(px, 115, zb), 4.0, &"doak", 0, 4.0)
		beam(Vector3(px, 115, zb), Vector3(px - s3 * 68, 184, zb), 4.0, &"doak", 0, 2.4)
		beam(Vector3(px - s3 * 63, 179, zb), Vector3(px - s3 * 68, 184, zb), 2.8, &"whitewash", 0)
		var rz := zb - s3 * 3
		bar(px - s3 * 60, 67, rz, px - s3 * 60 + 1, 178, rz + 1, &"ligger", 0)
		bar(px - s3 * 60 - 1, 170, mini(rz, zb), px - s3 * 60 + 2, 173, maxi(rz, zb), &"ligger", 0)
		var bx := px + s3 * 39
		wattle_round(bx, zb, 7.0, 46, 64, 8)
		ball(bx, 63, zb, 6.0, 3.0, 6.0, &"found", 1)
		for o: int in [-4, 4]:
			bar(bx + o, 60, zb, bx + o, 78 - absi(px + s3 * 39 - bx) - (4 if o == s3 * 4 else 0), zb + 1, &"ligger", 0)
	# the causeway's rails, a lantern for who comes late over the wet
	for s4: int in [-1, 1]:
		for k2 in 3:
			_pile(Vector3(cx + s4 * (34 + k2 * 2), -8, c + 38 + k2 * 10), Vector3(cx + s4 * (33 + k2 * 2), 22 + k2, c + 38 + k2 * 10), 1.6, k2)
		beam(Vector3(cx + s4 * 33, 14, c + 32), Vector3(cx + s4 * 38, 14, c + 60), 0.9, &"ligger", 0)
	_lantern(cx - 46, c + 54, 92, 1)
	_trap(w - 30, c + 6, DECK + 8)
	bar(w - 32, DECK + 9, c + 2, w - 28, DECK + 10, c + 7, &"doak", 0)
	_reed_bed(2, 34, c + 34, c + 58, 7)
	_reed_bed(cx + 46, w - 4, c + 34, c + 58, 8)
	watch = [[24, DECK, c - 13], [cx, 70, c - 12]]
	door = [cx, 1, c + 31, WAY * 2 - 12, 60]


## The sluice door: tarred boards in a silvered frame, the town's eel limed across them. It goes up on the sweeps' ropes.
func _shut_fenfolk() -> void:
	var z := 79
	for x in range(cx - WAY, cx + WAY, 7):
		bar(x, 0, z, x + 6, 64, z + 2, &"doak", x / 7)
	for y: int in [2, 58]:
		bar(cx - WAY, y, z - 1, cx + WAY - 1, y + 5, z + 4, &"goak", y)
	for s: int in [-1, 1]:
		bar(cx + s * 26 - 2, 0, z - 1, cx + s * 26 + 1, 65, z + 4, &"goak", 1)
	for x2 in range(cx - 20, cx + 20):
		var t := float(x2 - cx + 20) / 40.0
		var y2 := 32 + int(sin(t * TAU * 1.25) * 12.0)
		var thick := 1 + int(3.0 * sin(PI * minf(t * 0.75 + 0.3, 1.0)))
		var steep := int(absf(cos(t * TAU * 1.25)) * 2.0)
		bar(x2, y2 - thick - steep, z + 3, x2, y2 + thick + steep, z + 3, &"whitewash", 0)
	bar(cx - 16, 44, z + 3, cx - 15, 45, z + 3, &"doak", 0)
	door = [cx, 1, z + 4, WAY * 2 - 6, 60]
	shuts = {"how": "lift", "by": WAY_H + 2}


func _breach_fenfolk() -> void:
	_broken = true
	_wall_fenfolk()
	breach(40, &"mud", 5)
	for k in 5:                                                       # boards thrown over the mud by those who came in
		var x := cx - 17 + k * 8
		var z0 := 34 - k * 3
		for z in range(z0, 94 + k * 2):
			var bx := x + k - 5 + (z - z0) * (k - 1) / 60
			var by := 8 - (z - z0) * 6 / 60
			bar(bx, 0, z, bx + 5, by - 2, z, &"mud", k)
			bar(bx, by - 1, z, bx + 5, by, z, &"plank", k)
	_reeds_over(103, 72, 17, 14, 0, 22)                                # a roof come down whole
	_pile(Vector3(24, 6, 46), Vector3(8, 14, 94), 2.6, 1)               # and piles drawn
	_pile(Vector3(20, 3, 60), Vector3(34, 5, 99), 2.6, 2)
	for s: int in [-1, 1]:                                             # what still stands, snapped
		beam(Vector3(cx + s * 40, -8, 62), Vector3(cx + s * 47, 40 + s * 9, 50), 2.6, &"doak", 1)
		beam(Vector3(cx + s * 47, 41 + s * 9, 50), Vector3(cx + s * 48, 46 + s * 9, 49), 1.2, &"freshoak", 1)


# ------------------------------------------------------------------ hedgefolk

## The hedge from x0 to x1 along the line c: a dark heart, over it cushions of leaf, each of one shade. tall and thick: by x.
## round: a run's two ends meet, so what bulges over the one end comes in at the other.
func _hedge(x0: int, x1: int, c: int, tall: Callable, thick: Callable, low: int, round_it: bool) -> void:
	for x in range(x0, x1 + 1):
		var t := float(tall.call(x)) - 5.0
		var hz := float(thick.call(x)) - 4.0
		for z in range(int(-hz), int(hz) + 1):
			bar(x, 0, c + z, x, int(t - 12.0 * pow(absf(float(z)) / hz, 4.0)), c + z, &"turf", 3)
	var n := int(round(float(x1 - x0 + 1) / 11.6))
	var step := float(x1 - x0 + 1) / float(n)
	for i in n:
		var own := 7 if round_it and (i < 2 or i > n - 3) else sd % 97       # the ends are the same in every run
		var bx := float(x0) + (float(i) + 0.5) * step
		var t2 := float(tall.call(int(bx)))
		var hz2 := float(thick.call(int(bx)))
		var at: Array = []                                                     # [y, z, shades]
		var y := float(low)
		while y < t2 - 13.0:
			at.append([y, hz2 - 4.0, [0, 2, 1]])
			y += 11.0
		at.append([t2 - 8.0, hz2 * 0.42, [1, 3, 4]])
		if hz2 > 20.0:
			at.append([t2 - 11.0, hz2 * 0.72, [1, 0, 3]])
		at.append([t2 - 8.0, -hz2 * 0.35, [1, 3, 0]])
		if t2 - 20.0 > float(BANK):
			at.append([t2 - 19.0, -hz2 + 5.0, [0, 2, 1]])
		for j in at.size():
			var r := 7.0 + VoxelVolume.hash3(i, j, own) * 2.6
			var jx := bx + (VoxelVolume.hash3(i, j, own + 1) - 0.5) * 9.0 + (step * 0.5 if j % 2 == 1 else 0.0)
			var jy := float(at[j][0]) + (VoxelVolume.hash3(i, j, own + 2) - 0.5) * 6.0
			var sh: int = at[j][2][int(VoxelVolume.hash3(i, j, own + 3) * 2.99)]
			for turn: int in ([-w, 0, w] if round_it else [0]):
				ball(jx + turn, jy, c + float(at[j][1]), r + 1.0, r * 0.86, r * 0.8, &"leaf", sh)
			if VoxelVolume.hash3(i, j, own + 4) > 0.55 and float(at[j][1]) > 0.0:   # a wild rose here and there
				var z2 := int(c + float(at[j][1]) + r * 0.8)
				bar(int(jx), int(jy), z2 - 2, int(jx) + 1, int(jy) + 1, z2 + 1, &"rosewash", i)


## The foot of it: stems half cut and laid over, stakes, the binding along their heads.
func _laid(x0: int, x1: int, z: int, wrap: bool) -> void:
	for x in range(x0 - 48, x1, 12):
		if not wrap and (x < x0 or x + 40 > x1):
			continue
		var i := posmod(x, 128) / 12
		bough([Vector3(x, 4, z - 3), Vector3(x + 7, 16, z), Vector3(x + 40, 38, z + 1)], 2.4, 1.3, &"bark", 2 + i % 2)
	for x2 in range(x0 - posmod(x0, 16) + 8, x1 + 1, 16):
		beam(Vector3(x2, -6, z + 2), Vector3(x2, 45, z + 2), 1.5, &"goak", x2 / 16)
	for x3 in range(x0 - posmod(x0, 16), x1 + 1, 16):
		var o := posmod(x3 / 16, 2)
		bar(maxi(x3, x0), 38 + o * 2, z + 2, mini(x3 + 15, x1), 39 + o * 2, z + 4, &"freshoak", 0)
		bar(maxi(x3, x0), 40 - o * 2, z + 2, mini(x3 + 15, x1), 41 - o * 2, z + 4, &"freshoak", 1)


## The bank under it and the walk behind, earth held by a hurdle.
func _hedge_bank(x0: int, x1: int, c: int) -> void:
	bar(x0, -8, c - 28, x1, BANK - 2, c - 8, &"dirt", 1)
	for x in range(x0 - posmod(x0, 16), x1 + 1, 16):
		for z in range(c - 28, c - 7, 7):
			bar(maxi(x, x0), BANK - 2, z, mini(x + 15, x1), BANK - 1, mini(z + 6, c - 8), &"turf", int(VoxelVolume.hash3(x, z, 8) * 2.99))
	wattle(x0, x1, c - 31, 0, BANK, -1)
	for x2 in range(x0 - posmod(x0, 16) + 8, x1 + 1, 16):
		bar(x2, -6, c - 32, x2 + 1, BANK + 2, c - 31, &"goak", x2 / 16)
	for z2 in range(c - 8, c + 27):
		var up := 7 - maxi(z2 - c - 17, 0) / 3 * 2
		bar(x0, -8, z2, x1, up - 1, z2, &"dirt", 1)
		for x3 in range(x0 - posmod(x0, 16), x1 + 1, 16):
			bar(maxi(x3, x0), up - 1, z2, mini(x3 + 15, x1), up, z2, &"turf", int(VoxelVolume.hash3(x3, z2 / 4, 9) * 3.99))


## A crown clipped like an old hat: a brim, a crooked point fallen to the side s.
func _hat_tree(x: int, z: int, y0: int, r: float, rise: int, bend: float) -> void:
	for k in range(0, rise, 2):
		var t := float(k) / float(rise)
		var tier := posmod(k, 11)
		var q := r * (0.62 * pow(1.0 - t, 0.85) + 0.38 * exp(-t * 11.0)) + (1.4 if tier < 9 else 0.0)
		if k < 4:
			q -= float(4 - k) * 1.2
		q = maxf(q, 2.0)
		var off := bend * pow(t, 2.4)
		var ox := x + int(off) / 2 * 2
		for dz in range(-int(q * 0.5) - 1, int(q * 0.5) + 1):
			if absf(float(dz * 2 + 1)) > q:
				continue
			var s := int(sqrt(q * q - float((dz * 2 + 1) * (dz * 2 + 1))) * 0.5 + 0.5) * 2
			bar(ox - s, y0 + k, z + dz * 2, ox + s - 1, y0 + k + 1, z + dz * 2 + 1, &"leaf", [0, 1, 3, 1, 4, 3, 1][mini(k / 11, 6)] if tier < 9 else 0)
	var tip := Vector3(x + int(bend * 0.88) / 2 * 2, y0 + rise - 2, z)
	bough([tip, tip + Vector3(signf(bend) * 8, 2, 0), tip + Vector3(signf(bend) * 11, -4, 0)], 2.2, 1.2, &"leaf", 1)


func _cushion(x: float, y: float, z: float, r: float, i: int) -> void:
	ball(x, y - r * 0.2, z, r, r * 0.62, r, &"leaf", 2)
	ball(x, y, z, r - 0.8, r * 0.7, r - 0.8, &"leaf", i)


## A lantern cut from a pumpkin.
func _pumpkin(x: int, y: int, z: int, r: int) -> void:
	for k: int in [-1, 1]:
		ball(x + k * r * 0.55, y, z, r * 0.62, r * 0.8, r * 0.85, &"tile", 2)
	ball(x, y, z, r * 0.55, r * 0.88, r, &"pot", 0)
	bar(x - 1, y + int(r * 0.8), z - 1, x, y + int(r * 0.8) + 4, z, &"turf", 3)
	for s: int in [-1, 0, 1]:                                          # three slits, the light behind them
		var tall := r / 2 - absi(s)
		bar(x + s * r / 2, y - tall, z + r - 4, x + s * r / 2 + (1 if r > 7 else 0), y + tall, z + r, &"ember", 0)


## The mark that turns ill luck away: a limed round with a star in it.
func _hex(x: int, y: int, z: int, r: int) -> void:
	disc(x, y, z - 2, z, 0.0, float(r), &"whitewash", 0)
	disc(x, y, z - 2, z + 1, float(r) - 1.0, float(r) + 1.0, &"rpaint", 0)
	for k in 3:
		var a := PI * float(k) / 3.0 + PI / 6.0
		var v := Vector3(cos(a), sin(a), 0) * (float(r) - 2.0)
		beam(Vector3(x, y, z + 1) - v, Vector3(x, y, z + 1) + v, 0.8, &"rpaint", 1)


func _wall_hedgefolk() -> void:
	var c := 36
	var a1 := (VoxelVolume.hash3(sd % 89, 1, 51) - 0.5) * 14.0
	var a2 := 5.0 + VoxelVolume.hash3(sd % 89, 2, 51) * 4.0
	var tall := func(x: int) -> float:                              # its back rises and dips, and is the same at both ends
		var u := TAU * float(x) / 128.0
		return 61.0 + a1 * sin(u) + a2 * sin(u * 2.0)
	_hedge_bank(0, w - 1, c)
	_hedge(0, w - 1, c, tall, func(_x: int) -> float: return 17.0, 47, true)
	_laid(0, w - 1, c + 14, true)
	var s := 1.0 if VoxelVolume.hash3(sd % 89, 3, 51) > 0.5 else -1.0
	if _broken:
		for q: int in [-1, 1]:                                          # two of its trees, burnt to the fork
			var x := cx + q * 51
			bough([Vector3(x, 0, c), Vector3(x + q * 3, 50, c), Vector3(x - q * 2, 84, c + 2)], 5.0, 3.4, &"char", 0)
			bough([Vector3(x - q * 2, 82, c + 2), Vector3(x + q * 5, 96, c), Vector3(x + q * 3, 112 + q * 9, c - 2)], 2.8, 1.0, &"char", 1)
			bough([Vector3(x, 70, c + 1), Vector3(x - q * 11, 84, c + 4), Vector3(x - q * 12, 95, c + 3)], 2.2, 0.9, &"char", 2)
	else:
		bough([Vector3(33, 0, c), Vector3(38, 44, c), Vector3(28, 66, c), Vector3(34, 88, c)], 5.4, 3.6, &"bark", 2)
		_hat_tree(34, c, 82, 20.0, 42, 15.0 * s)
		bough([Vector3(98, 0, c), Vector3(92, 50, c), Vector3(99, 72, c), Vector3(94, 90, c)], 4.4, 2.6, &"bark", 3)
		bough([Vector3(96, 66, c), Vector3(106, 74, c + 1), Vector3(109, 82, c + 1)], 2.4, 1.6, &"bark", 3)
		_cushion(94, 96, c, 13.0, 3)
		_cushion(110, 84, c + 1, 8.0, 1)
		if VoxelVolume.hash3(sd % 89, 4, 51) > 0.5:                      # on every other run a mark against ill luck
			_hex(72, 28, c + 22, 7)
			beam(Vector3(72, -6, c + 19), Vector3(72, 40, c + 19), 1.4, &"goak", 0)
	clear(cx - 7, BANK, c - 28, cx + 7, BANK + 34, c - 19)
	watch = [[cx, BANK, c - 23]]
	door = [cx, 1, c + 16, 12, 30]


## A hare sat up, clipped from the hedge; s: the way it looks.
func _hare(x: int, y: int, z: int, s: int) -> void:
	ball(x - s * 3, y + 11, z, 12.0, 11.0, 8.0, &"leaf", 1)
	beam(Vector3(x - s * 2, y + 12, z), Vector3(x + s * 6, y + 30, z), 8.5, &"leaf", 1, 6.0)
	ball(x + s * 9, y + 37, z, 7.5, 6.5, 6.0, &"leaf", 3)
	ball(x + s * 15, y + 35, z, 4.0, 4.0, 4.0, &"leaf", 3)
	bough([Vector3(x + s * 8, y + 41, z - 3), Vector3(x + s * 5, y + 54, z - 3), Vector3(x + s * 1, y + 66, z - 3)], 2.8, 1.8, &"leaf", 3)
	bough([Vector3(x + s * 10, y + 41, z + 3), Vector3(x + s * 12, y + 55, z + 3), Vector3(x + s * 11, y + 69, z + 3)], 2.8, 1.8, &"leaf", 4)
	beam(Vector3(x + s * 7, y + 24, z), Vector3(x + s * 16, y + 17, z), 3.0, &"leaf", 3, 2.4)
	ball(x - s * 15, y + 6, z, 4.0, 4.0, 4.0, &"leaf", 4)
	bar(x + s * 11 - 1, y + 38, z + 5, x + s * 11, y + 39, z + 6, &"ochre", 0)


## A cat with its back up.
func _cat(x: int, y: int, z: int, s: int) -> void:
	for k in 15:                                                        # the arch of the back
		var u := float(k) / 7.0 - 1.0
		ball(x + u * 14.0, y + 31.0 - u * u * 9.0, z, 6.5, 7.5, 7.0, &"leaf", 1)
	for q: Array in [[-17, -3], [-12, 4], [11, 4], [16, -3]]:
		beam(Vector3(x + s * int(q[0]), y - 4, z + int(q[1])), Vector3(x + s * (int(q[0]) * 4 / 5), y + 20, z + int(q[1])), 2.4, &"leaf", 2 if int(q[1]) < 0 else 0, 4.0)
	ball(x + s * 20, y + 28, z, 7.5, 6.5, 6.5, &"leaf", 3)
	for o: int in [-4, 4]:
		beam(Vector3(x + s * 20 + o, y + 32, z), Vector3(x + s * 20 + o * 3 / 2, y + 41, z), 2.6, &"leaf", 3, 0.8)
	bough([Vector3(x - s * 16, y + 22, z), Vector3(x - s * 24, y + 38, z), Vector3(x - s * 18, y + 52, z), Vector3(x - s * 23, y + 62, z)], 3.4, 2.4, &"leaf", 3)
	for o2: int in [-3, 3]:
		bar(x + s * 20 + o2 - 1, y + 29, z + 5, x + s * 20 + o2, y + 30, z + 7, &"ochre", 0)


func _gate_hedgefolk() -> void:
	var c := 56
	var tall := func(x: int) -> float:
		var u := absf(float(x - cx)) / 84.0
		return 63.0 + 29.0 * pow(maxf(1.0 - u * u, 0.0), 1.5) + 3.0 * sin(float(x) * 0.13)
	var thick := func(x: int) -> float: return 17.0 + 8.0 * clampf(1.7 - absf(float(x - cx)) / 34.0, 0.0, 1.0)
	_hedge_bank(0, 41, c)
	_hedge_bank(w - 42, w - 1, c)
	_hedge(0, w - 1, c, tall, thick, 47, false)
	_laid(0, 42, c + 14, false)
	_laid(w - 43, w - 1, c + 14, false)
	# the walk over the bower, behind the beasts, on two ladders
	for x in range(cx - 40, cx + 40, 7):
		bar(x, 84, c - 24, x + 5, 85, c - 4, &"plank", x)
	for s: int in [-1, 1]:
		bough([Vector3(cx + s * 44, -4, c - 25), Vector3(cx + s * 41, 50, c - 25), Vector3(cx + s * 43, 100, c - 24)], 2.6, 1.6, &"bark", 2)
		beam(Vector3(cx + s * 26, 70, c - 20), Vector3(cx + s * 26, 85, c - 20), 1.6, &"bark", 3)
		for k in 8:
			bar(cx + s * 52 - 4, BANK + k * 6, c - 27, cx + s * 52 + 4, BANK + k * 6, c - 26, &"goak", 0)
		for o: int in [-5, 5]:
			bar(cx + s * 52 + o, BANK - 2, c - 27, cx + s * 52 + o, 92, c - 26, &"goak", 1)
	bar(cx - 56, 85, c - 26, cx + 56, 86, c - 24, &"goak", 1)
	clear(cx - 38, 86, c - 23, cx + 38, 128, c - 6)
	bar(cx - 43, 97, c - 25, cx + 43, 98, c - 24, &"goak", 0)
	_hare(cx - 25, 87, c + 9, 1)
	_cat(cx + 28, 87, c + 9, -1)
	# the round way
	for z in range(0, d):
		for y in range(-8, EYE_Y + EYE + 1):
			var q := float(EYE * EYE - (maxi(y, 0) - EYE_Y) * (maxi(y, 0) - EYE_Y))
			if q >= 0.0:
				var s2 := int(sqrt(q))
				clear(cx - s2, y, z, cx + s2, y, z)
	# two oaks bent over it, before and behind, and lighter hoops between
	for hoop: Array in [[c + 28, 5.0, EYE + 5], [c - 27, 3.4, EYE + 4], [c + 14, 1.6, EYE + 2], [c, 1.6, EYE + 2], [c - 14, 1.6, EYE + 2]]:
		var pts: Array = []
		for k2 in 25:
			var a := deg_to_rad(-48.0 + 276.0 * float(k2) / 24.0)
			var wob := sin(float(k2) * 1.9) * (1.0 if float(hoop[1]) > 3.0 else 0.0)
			pts.append(Vector3(cx + cos(a) * (float(hoop[2]) + wob), EYE_Y + sin(a) * (float(hoop[2]) + wob), hoop[0]))
		for s3: int in [0, 1]:                                             # each grows from its own foot to the crown
			var half: Array = pts.slice(0, 14) if s3 == 0 else pts.slice(12, 25)
			if s3 == 1:
				half.reverse()
			bough(half, float(hoop[1]), float(hoop[1]) * 0.7, &"bark", 2 + s3)
	for s4: int in [-1, 1]:                                               # their roots
		for r: Array in [[14, 4], [6, 15], [20, -2]]:
			beam(Vector3(cx + s4 * 36, 9, c + 28), Vector3(cx + s4 * (36 + int(r[0])), -3, c + 28 + int(r[1])), 4.0, &"bark", 2, 1.8)
	_hex(cx, EYE_Y + EYE + 9, c + 35, 9)
	# the tall tree of the one side and the low one of the other
	bough([Vector3(24, 0, c), Vector3(17, 40, c), Vector3(27, 70, c), Vector3(21, 104, c)], 7.0, 4.6, &"bark", 2)
	_hat_tree(23, c, 98, 22.0, 78, 24.0)
	bough([Vector3(w - 20, 0, c), Vector3(w - 27, 48, c), Vector3(w - 18, 74, c), Vector3(w - 25, 96, c)], 5.6, 3.4, &"bark", 3)
	bough([Vector3(w - 20, 70, c), Vector3(w - 11, 80, c), Vector3(w - 11, 88, c)], 2.6, 1.8, &"bark", 3)
	_cushion(w - 26, 103, c, 15.0, 3)
	_cushion(w - 25, 118, c, 9.0, 4)
	_cushion(w - 11, 90, c, 9.0, 1)
	# a horn lantern on a bough let grow over the road's edge, and a pumpkin on a stump
	bough([Vector3(24, 74, c + 4), Vector3(32, 82, c + 24), Vector3(44, 80, c + 40), Vector3(51, 82, c + 46)], 2.8, 1.3, &"bark", 2)
	bar(50, 70, c + 45, 50, 82, c + 45, &"ligger", 0)
	bar(46, 57, c + 41, 54, 68, c + 49, &"ligger", 0)
	bar(47, 58, c + 40, 53, 66, c + 50, &"pane", 0)
	bar(45, 58, c + 42, 55, 66, c + 48, &"pane", 0)
	bar(45, 56, c + 40, 55, 57, c + 50, &"goak", 1)
	for k3 in 4:
		bar(45 + k3, 68 + k3, c + 40 + k3, 55 - k3, 68 + k3, c + 50 - k3, &"goak", 1)
	slab(w - 32, c + 44, -6, 13, 9.0, &"logwall")
	slab(w - 32, c + 44, 13, 14, 8.0, &"freshoak")
	_pumpkin(w - 32, 22, c + 44, 9)
	_pumpkin(w - 15, 5, c + 45, 6)
	clear(15, BANK, c - 28, 29, BANK + 34, c - 19)
	watch = [[22, BANK, c - 23], [cx, 86, c - 14]]
	door = [cx, 1, c + 28, 44, 56]


## The round door: two half moons of briar woven on stakes, hung on the oaks either side.
func _shut_hedgefolk() -> void:
	var z := 72
	for y in range(0, EYE_Y + EYE):
		for x in range(cx - EYE + 1, cx + EYE):
			var q := Vector2(float(x) + 0.5 - cx, y - EYE_Y).length()
			if q > EYE - 0.5 or x == cx:
				continue
			var rim := q > EYE - 4.5 or absi(x - cx) < 4 or y < 3
			if rim:
				bar(x, y, z - 1, x, y, z + 4, &"dpaint", 0 if x < cx else 2)
			else:
				var row := y / 4
				var o := posmod(x / 7 + row, 2)
				bar(x, y, z + o, x, y, z + 1 + o, &"daub" if posmod(row, 5) != 2 else &"bark", int(VoxelVolume.hash3(row, 1 if x < cx else 2, 6) * 97.0))
				bar(x, y, z, x, y, z, &"bark", 0)
	for s: int in [-1, 1]:
		for k in 4:
			var ex := cx + s * (8 + k * 7)
			var e := int(sqrt(float((EYE - 4) * (EYE - 4) - (ex - cx) * (ex - cx))))
			bar(ex, maxi(EYE_Y - e, 0), z + 2, ex + 1, EYE_Y + e, z + 3, &"goak", k)
		bough([Vector3(cx + s * 5, 6, z + 4), Vector3(cx + s * 22, 20, z + 5), Vector3(cx + s * 12, 38, z + 4), Vector3(cx + s * 27, 48, z + 4)], 1.5, 1.0, &"bark", 1)
		for t: Array in [[20, 19], [15, 34], [23, 45], [11, 12]]:            # leaf and flower on the briar yet
			ball(cx + s * int(t[0]), int(t[1]), z + 5, 3.0, 2.4, 2.0, &"leaf", int(t[0]))
			bar(cx + s * int(t[0]), int(t[1]), z + 5, cx + s * int(t[0]) + 1, int(t[1]) + 1, z + 8, &"rosewash", 0)
		disc(cx + s * 6, EYE_Y, z + 5, z + 5, 2.0, 3.6, &"ochre", 0)
	door = [cx, 1, z + 4, 60, 56]
	shuts = {"how": "swing", "hinges": [[cx - EYE, z + 1], [cx + EYE, z + 1]], "deg": 88}


func _tower_hedgefolk() -> void:
	var s := 1.0 if VoxelVolume.hash3(sd % 89, 3, 52) > 0.5 else -1.0
	var top := 108
	var mid := func(y: float) -> float: return s * 6.0 * sin(y * 0.045)       # the bole's own crook
	for y in range(-8, top - 4, 4):
		var ox := float(mid.call(float(y)))
		var r := 21.0 + 15.0 * exp(-maxf(float(y), 0.0) / 13.0) + 7.0 * exp(float(y - top) / 14.0)
		var m := int(r) + 6
		for z in range(maxi(cz - m, 0), mini(cz + m, d)):
			for x in range(maxi(cx + int(ox) - m, 0), mini(cx + int(ox) + m, w)):
				var v := Vector2(float(x - cx) - ox, float(z - cz))
				var q := v.length()
				if q > r + 5.0:
					continue
				var a := v.angle() + float(y) * 0.006 * s
				var rib := sin(a * 7.0 + sin(float(y) * 0.05) * 0.6)
				if q <= r + rib * (1.8 + 4.0 * exp(-maxf(float(y), 0.0) / 9.0)):
					bar(x, y, z, x, y + 3, z, &"bark" if rib < 0.25 else &"pinebark", int((a + PI) * 7.0 / TAU + 0.25) if rib >= 0.25 else 1)
	# the floor in its crown, a woven breast, boughs that hold the hat
	for x2 in range(cx - 33, cx + 33, 7):
		var e := int(sqrt(maxf(33.0 * 33.0 - pow(maxf(absf(float(x2 - cx)), absf(float(x2 + 5 - cx))), 2.0), 0.0)))
		bar(x2, top - 2, cz - e, x2 + 5, top - 1, cz + e, &"plank", x2)
	slab(cx, cz, top - 5, top - 3, 29.0, &"doak")
	wattle_round(cx, cz, 31.0, top, top + 14, 14)
	for k in 7:
		var a2 := TAU * (float(k) + 0.35) / 7.0
		var dv := Vector3(cos(a2), 0, sin(a2))
		var o := Vector3(cx, 0, cz)
		bough([o + dv * 20.0 + Vector3(0, 84, 0), o + dv * 32.0 + Vector3(0, top - 2, 0), o + dv * 29.0 + Vector3(0, top + 20, 0), o + dv * 25.0 + Vector3(0, top + 42, 0)], 3.6, 2.0, &"bark", 2 + k % 2)
		_cushion(cx + dv.x * 30.0, top - 14 + (k * 5) % 8, cz + dv.z * 30.0, 8.0 + float(k * 3 % 4), [0, 1, 3][k % 3])
	# the hat: a wide brim gone wavy, a tall crown, its point fallen over
	var y0 := top + 32
	var rise := 80
	for k2 in range(0, rise, 2):
		var t := float(k2) / float(rise)
		var r2 := 28.0 * pow(1.0 - t, 0.9) + 18.0 * exp(-t * 13.0) + 1.5
		var off := s * 27.0 * pow(t, 2.6) + s * 3.0 * sin(t * 9.0)
		for z2 in range(-int(r2) - 1, int(r2) + 2):
			for x3 in range(-int(r2) - 1, int(r2) + 2):
				var q2 := Vector2(x3, z2).length()
				if q2 > r2:
					continue
				var a3 := atan2(float(z2), float(x3)) + PI
				var wave := int(2.6 * sin(a3 * 3.0) * maxf(q2 - 28.0, 0.0) / 18.0)
				var row := k2 / 5
				bar(cx + int(off) + x3, y0 + k2 + wave - (1 if k2 > 0 else 0), cz + z2, cx + int(off) + x3, y0 + k2 + wave + 1, cz + z2, &"shingle", int(VoxelVolume.hash3(int(a3 * (3.5 - t * 1.6) + float(row % 2) * 0.5), row, 9) * 97.0))
	for k3 in 4:                                                            # its band
		var r3 := 28.0 * pow(1.0 - 0.2, 0.9) + 3.6
		drum(cx + int(s * 3.4), cz, y0 + 15 + k3, y0 + 15 + k3, r3 - 5.0, r3, &"rpaint")
	var tip := Vector3(cx + s * 28.0, y0 + rise - 2, cz)
	bough([tip, tip + Vector3(s * 7, 2, 0), tip + Vector3(s * 13, -4, 0), tip + Vector3(s * 14, -11, 0)], 3.0, 1.4, &"shingle", 1)
	# a round door between the roots, lights in the bole, a lantern under the brim
	disc(cx, 17, cz + 20, cz + 34, 0.0, 17.0, &"bark", 2)
	disc(cx, 17, cz + 33, cz + 36, 13.6, 17.0, &"goak", 0)
	for x4 in range(cx - 13, cx + 14, 5):
		var e2 := int(sqrt(maxf(190.0 - float((x4 + 2 - cx) * (x4 + 2 - cx)), 0.0)))
		bar(x4, 17 - e2, cz + 34, x4 + 4, 17 + e2, cz + 35, &"dpaint", (x4 - cx + 15) / 5)
	ball(cx + 8, 17, cz + 36, 1.6, 1.6, 1.6, &"ochre", 0)
	for q3: Array in [[-6, 56, 6], [7, 80, 5]]:
		var wx := cx + int(q3[0]) + int(mid.call(float(q3[1])))
		disc(wx, q3[1], cz + 10, cz + 24, 0.0, float(q3[2]) + 2.0, &"goak", 1)
		disc(wx, q3[1], cz + 25, cz + 25, 0.0, float(q3[2]), &"pane", 0)
		bar(wx, int(q3[1]) - int(q3[2]), cz + 25, wx, int(q3[1]) + int(q3[2]), cz + 26, &"goak", 0)
		bar(wx - int(q3[2]), q3[1], cz + 25, wx + int(q3[2]), q3[1], cz + 26, &"goak", 0)
	var lx := cx - int(s * 20.0)
	bar(lx, top + 22, cz + 36, lx, y0 + 4, cz + 36, &"ligger", 0)
	_pumpkin(lx, top + 18, cz + 36, 6)
	watch = [[cx, top, cz]]
	door = [cx, 1, cz + 35, 20, 30]


func _breach_hedgefolk() -> void:
	_broken = true
	_wall_hedgefolk()
	breach(34, &"ash", 6)
	# the fire ate outwards from the gap: black, then the living hedge again
	var black: Array = pal.groups[&"char"]
	for y in range(0, 100):
		for z in range(0, 72):
			for x in w:
				var far := absf(float(x - cx)) - 25.0 - float(y) * 0.16
				if far > 27.0 or not filled(x, y, z):
					continue
				var edge := 15.0 + (VoxelVolume.hash3(x / 5, y / 5, z / 5) - 0.5) * 20.0
				if far < edge and (z > 24 or y > 12) and (absi(x - cx) > 28 or y > 11):
					if y < 24 and VoxelVolume.hash3(x / 3, y / 2, z / 3) > 0.965:
						shade(x, y, z, &"ember", 1)
					else:
						vol.set_voxel(x, y + Y0, z, int(black[int(VoxelVolume.hash3(x / 5, y / 5, z / 5) * 2.99)]))
	for k in 9:                                                             # what is left of the stakes
		var sx: int = cx + [-33, -25, -20, 19, 24, 31, 36, -38, 28][k]
		var sz: int = [50, 44, 66, 48, 62, 40, 58, 60, 26][k]
		beam(Vector3(sx, -4, sz), Vector3(sx + k % 5 - 2, 18 + (k * 7) % 15, sz + k % 3), 1.5, &"char", k, 0.8)
	bough([Vector3(cx + 30, 9, 34), Vector3(cx + 25, 9, 60), Vector3(cx + 34, 4, 90)], 3.6, 1.6, &"char", 0)
