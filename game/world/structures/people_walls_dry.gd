extends PeopleWalls
## Town walls of the dry lands (PeopleWalls: five pieces a people, outer face to +z).
##   wellfolk   hand-plastered mud, its round buttresses run up past the parapet as horns; palm beams left in it for the plasterers;
##              towers that taper to a wind catcher; free water by the gate
##   steppe     a people that moves: wagons and felt drawn up in a ring on a low bank, lances and horse-tails high over it; the gate
##              two standards braced by crossed beams that end in ram's horns, shut by a wagon

const PIECES := {
	&"wall_wellfolk": Vector3i(128, 124, 60), &"gate_wellfolk": Vector3i(168, 214, 112), &"tower_wellfolk": Vector3i(96, 208, 96), &"shut_wellfolk": Vector3i(168, 214, 112), &"breach_wellfolk": Vector3i(128, 124, 92),
	&"wall_steppe": Vector3i(128, 150, 96), &"gate_steppe": Vector3i(168, 222, 112), &"tower_steppe": Vector3i(96, 222, 96), &"shut_steppe": Vector3i(168, 222, 112), &"breach_steppe": Vector3i(128, 150, 112),
}
const FELT := &"canvas"

var _stormed := false                    # the breach: its poles are down already


# ------------------------------------------------------------------ strokes

## A round limb of one shade, thinner toward its end.
func _limb(a: Vector3, b: Vector3, r0: float, r1: float, g: StringName, i := 0) -> void:
	var n := int(ceil(a.distance_to(b) * 1.3)) + 1
	for k in n + 1:
		var t := float(k) / float(n)
		var p := a.lerp(b, t)
		var r := lerpf(r0, r1, t)
		for z in range(int(floor(p.z - r)), int(ceil(p.z + r)) + 1):
			for x in range(int(floor(p.x - r)), int(ceil(p.x + r)) + 1):
				var q := r * r + 0.4 - (float(x) - p.x) * (float(x) - p.x) - (float(z) - p.z) * (float(z) - p.z)
				if q < 0.0 or x < 0 or z < 0 or x >= w or z >= d:
					continue
				var e := sqrt(q)
				mass(x, int(ceil(p.y - e)), z, x, mini(int(floor(p.y + e)), h), z, g, i)


## The shade of hand-laid plaster at a place: a day's work is a patch as long as two arms reach.
func _patch(along: int, y: int) -> int:
	var row := floori(float(y + 8) / 13.0)
	return int(VoxelVolume.hash3(row, floori(float(along + int(VoxelVolume.hash3(row, 5, 2) * 24.0)) / 26.0) + 40, sd % 9) * 2.99)


## A round mud tower; `r_at` gives its radius at a height.
func _mud_round(x: int, z: int, y0: int, y1: int, r_at: Callable) -> void:
	for y in range(y0, y1 + 1):
		var r: float = r_at.call(y)
		for iz in range(z - int(r) - 1, z + int(r) + 2):
			var q := r * r - float((iz - z) * (iz - z))
			if q < 0.0:
				continue
			var half := int(sqrt(q))
			var deep := (r - 3.0) * (r - 3.0) - float((iz - z) * (iz - z))
			var core := int(sqrt(deep)) if deep > 0.0 else -1
			if core >= 0:
				mass(x - core, y, iz, x + core, y, iz, &"daub", 1)
			for ix in range(x - half, x + half + 1):
				if absi(ix - x) > core:
					mass(ix, y, iz, ix, y, iz, &"daub", _patch(int((atan2(float(iz - z), float(ix - x)) + PI) * 24.0) + x, y))


## A flat round of one shade.
func _disc(x: int, z: int, y0: int, y1: int, r: float, g: StringName, i := 0) -> void:
	for iz in range(-int(r), int(r) + 1):
		var half := int(sqrt(r * r - float(iz * iz)))
		mass(x - half, y0, z + iz, x + half, y1, z + iz, g, i)


## An egg of the great bird on a horn's tip: it sheds the rain.
func _egg(x: int, y: int, z: int) -> void:
	mass(x - 1, y, z, x + 1, y + 3, z, &"whitewash", 2)
	mass(x, y, z - 1, x, y + 3, z + 1, &"whitewash", 2)
	mass(x - 1, y + 1, z - 1, x + 1, y + 2, z + 1, &"whitewash", 2)
	mass(x, y + 4, z, x, y + 4, z, &"whitewash", 2)


## Palm beams left standing out of a round tower, a ring of them.
func _beams_round(x: int, z: int, y: int, r: float, n: int, out := 6.0) -> void:
	for k in n:
		var a := TAU * (float(k) + 0.5) / float(n)
		var v := Vector2(cos(a), sin(a))
		if VoxelVolume.hash3(k, y, x) > 0.12:
			_limb(Vector3(x + v.x * (r - 4.0), y, z + v.y * (r - 4.0)), Vector3(x + v.x * (r + out), y, z + v.y * (r + out)), 1.2, 1.2, &"wood", k)


## A horn of mud: round, blunt, a white egg on it.
func _horn(x: int, z: int, y0: int, y1: int, r: float, egg := true) -> void:
	for y in range(y0, y1 + 1):
		var t := float(y - y0) / float(y1 - y0 + 1)
		var q := r * sqrt(maxf(1.0 - pow(t, 2.4), 0.0))
		for iz in range(z - int(q), z + int(q) + 1):
			var half := int(sqrt(maxf(q * q - float((iz - z) * (iz - z)), 0.0)))
			mass(x - half, y, iz, x + half, y, iz, &"daub", 2)
	if egg:
		_egg(x, y1 + 1, z)


## A wind catcher: a square shaft with tall slots to every wind, poles through it, horns on its corners.
func _catcher(x: int, z: int, half: int, y0: int, y1: int) -> void:
	var y_slot := y1 - 34
	mass(x - half, y0, z - half, x + half, y1, z + half, &"daub", 2)
	for k: int in [-9, -2, 5]:
		for s: int in [-1, 1]:
			for deep in 2:
				var o := s * (half - deep)
				clear(x + k, y_slot, z + o, x + k + 4, y1 - 5, z + o)
				clear(x + o, y_slot, z + k, x + o, y1 - 5, z + k + 4)
	mass(x - half + 2, y_slot, z - half + 2, x + half - 2, y1 - 5, z + half - 2, &"soot", 1)
	mass(x - half - 1, y_slot - 5, z - half - 1, x + half + 1, y_slot - 3, z + half + 1, &"daub", 0)
	mass(x - half - 2, y1 - 2, z - half - 2, x + half + 2, y1, z + half + 2, &"daub", 0)
	for y: int in [y_slot - 9, y_slot + 14]:
		for q: int in [-half / 2, half / 2]:
			mass(x - half - 7, y, z + q, x + half + 7, y + 1, z + q + 1, &"wood", 0)
			mass(x + q, y + 3, z - half - 7, x + q + 1, y + 4, z + half + 7, &"wood", 1)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_horn(x + sx * (half - 1), z + sz * (half - 1), y1 + 1, y1 + 11, 3.0, false)


## Glazed tiles in fours: two blues and a yellow.
func _tile(x: int, y: int, z: int, along: int) -> void:
	var a := floori(float(along) / 4.0)
	var b := floori(float(y) / 4.0)
	var m := posmod(a + b, 4)
	if m == 0:
		mass(x, y, z, x, y, z, &"bluewash", 2)
	elif posmod(a - b, 4) == 2 and m == 2:
		mass(x, y, z, x, y, z, &"ochre", 0)
	else:
		mass(x, y, z, x, y, z, &"tunic", 1 if m == 2 else 2)


## Cloth on the slant between two heights along z, striped along x, hanging a little in its middle.
func _shade_cloth(x0: int, x1: int, z0: int, z1: int, y0: int, y1: int, a: int, b: int) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var t := float(z - z0) / float(z1 - z0)
			var y := int(round(lerpf(float(y0), float(y1), t) - 4.0 * sin(t * PI) - 1.5 * sin(float(x - x0) / float(x1 - x0) * PI)))
			mass(x, y - 1, z, x, y, z, &"rug" if posmod(x - x0, 14) < 7 else &"linen", a if posmod(x - x0, 14) < 7 else b)


# ------------------------------------------------------------------ wellfolk

func _wall_wellfolk() -> void:
	var walk := 72
	for x in w:
		var near := absi(posmod(x, 32) - 16)                         # from the middle of its buttress
		var bay := posmod(x + 16, 32) - 16                           # from the middle of the bay: 0 at the joint of two runs
		var bk := x / 32
		var tip := 106 + int(VoxelVolume.hash3(bk, sd % 13, 6) * 12.0)
		for y in range(-8, tip + 1):
			var face := 44 - maxi(y, 0) / 16
			var mid := 41 - maxi(y, 0) / 24
			var r := 11.0 - float(maxi(y, 0)) * 0.055
			if y > 82:
				r = 6.5 * sqrt(maxf(1.0 - pow(float(y - 82) / float(tip - 81), 2.4), 0.0))
			var bulge := int(sqrt(r * r - float(near * near))) if float(near) <= r else -1
			var z0 := 99
			var z1 := -1
			if y < walk:
				z0 = 15 + maxi(y, 0) / 30
				z1 = face
			else:
				var open := false
				for c: int in [-6, 0, 6]:                                # the parapet pierced with little gables
					open = open or (y >= 77 and y <= 83 and absi(bay - c) * 3 <= 83 - y)
				var up := 87 + (13 if absi(bay) <= 1 else (9 if absi(bay) <= 4 else (4 if absi(bay) <= 7 else 0)))
				if y <= up and not open:
					z0 = face - 4
					z1 = face
			if bulge >= 0:
				z0 = mini(z0, mid - bulge)
				z1 = maxi(z1, mid + bulge)
			if z1 >= z0:
				mass(x, y, z0, x, y, z1, &"daub", _patch(x, y) if y < 88 or bulge < 0 else 2)
				if bulge < 0 and y >= 88 and y > 84 + (13 if absi(bay) <= 1 else (9 if absi(bay) <= 4 else 4)):
					mass(x, y, z0, x, y, z1, &"whitewash", 0)             # the teeth dipped in lime
	for k in 4:                                                    # what the plasterers climb by
		var bx := 16 + k * 32
		mass(bx - 1, 0, 39, bx + 1, 1, 40, &"daub", 1)
		for y2: int in [30, 58]:
			for o: int in [-11, 0, 11]:
				if o != 0 and VoxelVolume.hash3(bx + o, y2, sd % 17) > 0.86:
					continue
				var from := (41 - y2 / 24 + int(11.0 - float(y2) * 0.055)) if o == 0 else 44 - y2 / 16
				var y3 := y2 + (0 if o == 0 else 7)
				mass(bx + o - 1, y3, 30, bx + o, y3 + 1, from + 6, &"wood", k + o)
		var t := 0
		while t < 40 and filled(bx, 100 + t, 38):
			t += 1
		_egg(bx, 99 + t, 38)
	for x2 in range(4, w, 8):                                      # the walk's own beams, their ends inward
		mass(x2, walk - 5, 13, x2 + 1, walk - 4, 24, &"wood", x2)
	mass(0, walk - 1, 17, w - 1, walk - 1, 34, &"sand", 0)
	watch = [[cx, walk, 25]]
	door = [cx, 1, 46, 12, 30]


func _tower_wellfolk() -> void:
	var r_at := func(y: int) -> float:
		var t := clampf(float(y) / 112.0, 0.0, 1.0)
		return lerpf(37.0, 24.0, t) + 2.5 * sin(t * PI)
	_mud_round(cx, cz, -8, 112, r_at)
	for k in 8:                                                     # ribs running up it
		var a := TAU * (float(k) + 0.5) / 8.0
		var v := Vector2(cos(a), sin(a))
		_limb(Vector3(cx + v.x * 36.0, 0, cz + v.y * 36.0), Vector3(cx + v.x * 25.0, 110, cz + v.y * 25.0), 5.0, 3.6, &"daub", k % 2)
	for y: int in [34, 60, 86]:
		_beams_round(cx, cz, y, r_at.call(y), 16, 6.0)
	_beams_round(cx, cz, 107, 26.0, 24, 5.0)
	_disc(cx, cz, 110, 113, 30.0, &"sand")
	mass(cx - 20, 113, cz - 20, cx + 20, 113, cz + 20, &"sand", 0)
	for iz in range(cz - 31, cz + 32):                             # the breast round its deck
		for ix in range(cx - 31, cx + 32):
			var q := Vector2(ix - cx, iz - cz).length()
			if q > 30.4 or q < 26.6:
				continue
			var along := int((atan2(float(iz - cz), float(ix - cx)) + PI) * 28.0)
			var c := posmod(along, 11) - 5
			for y2 in range(112, 127):
				if not (y2 >= 116 and y2 <= 122 and absi(c) * 3 <= 122 - y2):
					mass(ix, y2, iz, ix, y2, iz, &"daub", 1 if y2 < 125 else 2)
	for k2 in 8:
		var a2 := TAU * (float(k2) + 0.5) / 8.0
		_horn(cx + int(round(cos(a2) * 28.5)), cz + int(round(sin(a2) * 28.5)), 112, 141 + (k2 % 3) * 2, 4.4)
	_catcher(cx, cz, 11, 113, 190)
	_shade_cloth(cx - 13, cx + 13, cz + 10, cz + 29, 156, 149, 0, 0)    # a watchman's shade
	for s: int in [-1, 1]:
		mass(cx + s * 12, 112, cz + 27, cx + s * 12 + 1, 150, cz + 28, &"wood", 0)
	for q2: Array in [[0, 40], [1, 66], [-1, 90]]:                  # slits up the stair
		var zf := cz + int(r_at.call(int(q2[1])))
		clear(cx + int(q2[0]) * 9 - 1, int(q2[1]), zf - 8, cx + int(q2[0]) * 9 + 1, int(q2[1]) + 11, zf + 3)
	watch = [[cx, 114, cz + 19]]
	door = [cx, 1, cz + 37, 12, 30]


## The pointed arch's height over the way, `x` from its middle.
func _point(x: float) -> int:
	return 46 + int(round(sqrt(maxf(1600.0 - pow(absf(x) + 12.0, 2.0), 0.0))))


func _gate_wellfolk() -> void:
	# two swelling towers, a wind catcher on the one, a glazed dome on the other
	var ra := func(y: int) -> float:
		var t := clampf(float(y) / 118.0, 0.0, 1.0)
		return lerpf(24.0, 15.0, t) + 4.5 * sin(t * PI)
	var rb := func(y: int) -> float:
		var t := clampf(float(y) / 100.0, 0.0, 1.0)
		return lerpf(23.0, 16.0, t) + 4.5 * sin(t * PI)
	var bx := w - 29
	_mud_round(28, 56, -8, 118, ra)
	_mud_round(bx, 56, -8, 100, rb)
	for y: int in [30, 54, 78, 102]:
		_beams_round(28, 56, y, ra.call(y), 12, 5.0)
		if y < 90:
			_beams_round(bx, 56, y + 4, rb.call(y + 4), 12, 5.0)
	_disc(28, 56, 117, 120, 18.0, &"sand")
	_catcher(28, 56, 11, 119, 194)
	_disc(bx, 56, 99, 102, 20.0, &"sand")
	for k in 8:                                                     # the dome's open lantern
		var a := TAU * (float(k) + 0.5) / 8.0
		_limb(Vector3(bx + cos(a) * 15.0, 102, 56 + sin(a) * 15.0), Vector3(bx + cos(a) * 15.0, 120, 56 + sin(a) * 15.0), 2.6, 2.6, &"daub", 2)
	_disc(bx, 56, 119, 122, 18.4, &"whitewash")
	for iz in range(-17, 18):
		for ix in range(-17, 18):
			var q := Vector2(ix, iz).length()
			if q <= 17.0:
				var u := q / 17.0
				var top := 122 + int(sqrt(1.0 - u * u) * 19.0 + 9.0 * maxf(1.0 - u * 2.2, 0.0))
				var rib := posmod(int((atan2(float(iz), float(ix)) + PI) / TAU * 16.0), 2)
				mass(bx + ix, 122, 56 + iz, bx + ix, top, 56 + iz, &"tunic", 1 + rib)
	mass(bx - 1, 148, 55, bx + 1, 160, 57, &"ochre", 0)
	mass(bx - 2, 153, 54, bx + 2, 156, 58, &"ochre", 0)
	# the portal between them, higher than the walls, framed in tiles
	for x in range(42, w - 42):
		for y2 in range(-8, 101, 1):
			mass(x, y2, 34, x, y2, 82, &"daub", _patch(x, y2))
	mass(42, 100, 36, w - 43, 100, 80, &"sand", 0)
	for x2 in range(cx - 39, cx + 39):
		var from := absf(float(x2 - cx) + 0.5)
		for y3 in range(8, 101):
			var ring := y3 - _point(from)
			if from > 32.0 or y3 > 93:
				_tile(x2, y3, 83, x2 - cx)
			elif from < 28.0 and ring >= 0 and ring < 5 or from >= 28.0 and y3 < 50:
				mass(x2, y3, 82, x2, y3, 83, &"whitewash", int(float(y3 + int(from)) / 7.0) % 2)
			else:                                                       # spandrels of plain blue, a star in each
				var st := absi(absi(x2 - cx) - 22) + absi(y3 - 84)
				mass(x2, y3, 83, x2, y3, 83, &"ochre" if st < 5 else (&"bluewash" if st < 8 else &"tunic"), 0 if st < 8 else 2)
	for x3 in range(42, w - 42):                                     # its breast: stepped teeth to the road, a low one inward
		var m := posmod(x3 - cx + 7, 14) - 7
		var up := 111 + (11 if absi(m) <= 1 else (7 if absi(m) <= 3 else (3 if absi(m) <= 5 else 0)))
		mass(x3, 101, 79, x3, up, 83, &"daub", 2 if up > 111 else 1)
		if up > 111:
			mass(x3, up - 2, 79, x3, up, 83, &"whitewash", 0)
		mass(x3, 101, 34, x3, 108, 37, &"daub", 1)
	for m2 in range(-28, 29, 14):
		for j in 7:
			clear(cx + m2 + 7 - (6 - j) / 3, 103 + j, 78, cx + m2 + 7 + (6 - j) / 3, 103 + j, 84)
	# the way, and where the leaves hang: stone sockets, a shallow bay each side for them to lie in
	for z in range(28, 90):
		for x4 in range(cx - WAY, cx + WAY):
			clear(x4, -8, z, x4, _point(float(x4 - cx) + 0.5) - 1, z)
	clear(cx - WAY - 3, 0, 36, cx - WAY - 1, 60, 57)
	clear(cx + WAY, 0, 36, cx + WAY + 2, 60, 57)
	for s: int in [-1, 1]:
		var sx := cx + s * 31 - (1 if s > 0 else 0)
		mass(sx - 2, -4, 58, sx + 2, 5, 63, &"stone", 2)
		mass(sx - 2, 60, 52, sx + 2, 63, 63, &"wood", 0)
	# a pierced lamp on its chain
	mass(cx - 1, 77, 76, cx, 86, 77, IRON)
	mass(cx - 3, 69, 74, cx + 2, 76, 79, IRON)
	mass(cx - 2, 70, 73, cx + 1, 75, 80, &"pane", 0)
	mass(cx - 4, 70, 75, cx + 3, 75, 78, &"pane", 0)
	mass(cx - 2, 67, 75, cx + 1, 68, 78, IRON)
	_free_water()
	# a bench in the sun for those who wait, a rug on it
	mass(120, -4, 80, 160, 7, 93, &"daub", 0)
	mass(126, 8, 82, 150, 8, 93, &"rug", 0)
	mass(129, 8, 84, 147, 8, 91, &"rug", 2)
	mass(126, 2, 94, 150, 8, 94, &"rug", 0)
	watch = [[cx, 101, 56]]
	door = [cx, 1, 83, WAY * 2 - 12, 58]


## Free water for whoever comes: jars in a niche, a trough under them, cloth over both.
func _free_water() -> void:
	mass(6, -6, 74, 46, 50, 87, &"daub", 2)
	mass(4, 50, 74, 48, 53, 88, &"daub", 0)
	for x in range(10, 43):
		var q := absf(float(x) - 26.0)
		var top := 20 + int(round(sqrt(maxf(576.0 - pow(q + 8.0, 2.0), 0.0))))
		for y in range(12, 49):
			if q <= 14.0 and y < top and y >= 16:
				clear(x, y, 80, x, y, 88)
				_tile(x, y, 79, x)
			elif y < top + 4 or y < 16:
				_tile(x, y, 87, x)
	for j: Array in [[17, 3.5, 15], [27, 4.0, 19], [36, 3.1, 12]]:       # the jars
		for y2 in range(int(j[2]) + 1):
			var t := float(y2) / float(j[2])
			var r := float(j[1]) * (0.55 + 0.75 * sin(minf(t * 1.15, 1.0) * PI * 0.86)) if t < 0.86 else float(j[1]) * 0.55
			for iz in range(-6, 7):
				var half := r * r - float(iz * iz)
				if half >= 0.0:
					mass(int(j[0]) - int(sqrt(half)), 16 + y2, 86 + iz, int(j[0]) + int(sqrt(half)), 16 + y2, 86 + iz, &"pot", 1 if absf(t - 0.55) < 0.07 else 0)
	mass(4, -6, 88, 48, 9, 104, &"sand", 1)                           # the trough
	mass(3, 9, 93, 49, 10, 105, &"sand", 2)
	mass(7, 7, 95, 45, 12, 102, &"dirt", 0)
	clear(7, 8, 95, 45, 12, 102)
	mass(7, 6, 95, 45, 8, 102, &"tunic", 0)
	_shade_cloth(2, 50, 78, 109, 70, 58, 1, 0)
	for x2: int in [4, 47]:
		mass(x2, -4, 107, x2 + 1, 60, 108, &"wood", 0)
	mass(2, 56, 107, 50, 57, 108, &"wood", 1)
	mass(3, 66, 74, 49, 68, 79, &"wood", 1)


## Two leaves of palm board painted green, iron stars on them, a wicket with its own point.
func _shut_wellfolk() -> void:
	for x in range(cx - WAY, cx + WAY):
		if x == cx:
			continue
		var top := _point(float(x - cx) + 0.5) - 1
		mass(x, 0, 58, x, top, 62, &"dpaint", (x - cx + 28) / 7)
	for s: int in [-1, 1]:
		for y in range(6, 82, 9):
			for k in 4:
				var x2 := cx + s * (4 + k * 6)
				if y + 3 < _point(float(x2 - cx)) - 3 and (s < 0 or y > 38):
					mass(x2 - 1, y, 63, x2, y + 1, 64, &"ochre", 0)
		for y2: int in [2, 28, 55]:
			mass(cx + (2 if s > 0 else -WAY), y2, 63, cx + (WAY - 1 if s > 0 else -3), y2 + 1, 63, IRON)
	for x3 in range(cx + 5, cx + 22):
		var q := absf(float(x3 - cx) - 13.0)
		var up := 24 + int((8.0 - q) * 1.3)
		mass(x3, 1, 63, x3, up, 63, &"tunic" if q > 6.0 or q > 0.0 and up < 27 else &"wood", 1)
		if q <= 6.0:
			mass(x3, 1, 63, x3, up - 3, 63, &"wood", 2)
	mass(cx + 8, 14, 64, cx + 9, 17, 65, IRON)
	door = [cx, 1, 63, WAY * 2 - 6, 58]
	shuts = {"how": "swing", "hinges": [[cx - WAY, 60], [cx + WAY, 60]], "deg": 88}


func _breach_wellfolk() -> void:
	_wall_wellfolk()
	breach(28, &"daub", 10)
	for k in 6:                                                       # palm beams out of the broken courses, and beside the way
		var s := -1 if k % 2 == 0 else 1
		_limb(Vector3(cx + s * (50 + k), 4, 50 + k * 4), Vector3(cx + s * (26 + k * 2), 7 + k, 60 + k * 4), 1.6, 1.4, &"wood", k)
		mass(cx + s * 38 - 12, 36 + k * 6, 24 + (k * 5) % 14, cx + s * 38 + 12, 37 + k * 6, 25 + (k * 5) % 14, &"wood", k)


# ------------------------------------------------------------------ steppe riders

## A dry sod bank, `up` its height at each column; its sods an arm long.
func _sods(up_at: Callable) -> void:
	for z in d:
		for x in w:
			var up: int = up_at.call(x, z)
			if up <= 0:
				continue
			var row := z / 7
			var i := VoxelVolume.hash3((x + row * 5) / 12, row, 31)
			mass(x, -8, z, x, up - 2, z, &"dirt", 0)
			if i < 0.6:
				mass(x, up - 1, z, x, up, z, &"ridge", 0 if i < 0.36 else 1)
			else:
				mass(x, up - 1, z, x, up, z, &"path" if i > 0.86 else &"turf", 1 if i > 0.86 else 0)


func _disc_wheel(x: int, y: int, z: int, r: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := sqrt(float(dx * dx + dy * dy))
			if q > float(r) + 0.3:
				continue
			var spoke := absi(dx) <= 1 or absi(dy) <= 1 or absi(absi(dx) - absi(dy)) <= 1
			if q >= float(r) - 2.4:
				mass(x + dx, y + dy, z - 1, x + dx, y + dy, z + 1, &"oak", 0)
			elif q < 3.4:
				mass(x + dx, y + dy, z - 2, x + dx, y + dy, z + 2, &"oak", 1)
			elif spoke:
				mass(x + dx, y + dy, z, x + dx, y + dy, z, &"wood", 2)


func _shield(x: int, y: int, z: int, r: int, i: int) -> void:
	for dy in range(-r, r + 1):
		var half := int(sqrt(float(r * r - dy * dy) + 0.5))
		mass(x - half, y + dy, z, x + half, y + dy, z + 1, &"belt", 0)
		var inner := int(sqrt(maxf(float((r - 2) * (r - 2) - dy * dy) + 0.5, 0.0)))
		if absi(dy) <= r - 2:
			mass(x - inner, y + dy, z + 1, x + inner, y + dy, z + 1, &"rug", i)
	mass(x - 1, y - 1, z + 1, x + 1, y + 1, z + 2, &"ochre", 0)


## A wagon seen from its side, standing at y0: spoked wheels, a plank body, a felt tilt that rises to both ends.
func _wagon(x: int, y0: int, z: int, half: int, skirt := false) -> void:
	for sx: int in [-1, 1]:
		mass(x + sx * (half - 11) - 1, y0 + 11, z - 13, x + sx * (half - 11) + 1, y0 + 14, z + 13, &"oak", 0)
		for sz: int in [-1, 1]:
			_disc_wheel(x + sx * (half - 11), y0 + 12, z + sz * 14, 12)
	mass(x - half, y0 + 15, z - 11, x + half, y0 + 17, z + 11, &"oak", 1)
	for sz2: int in [-1, 1]:
		var zf := z + sz2 * 11
		for k in 3:
			mass(x - half, y0 + 18 + k * 4, mini(zf, zf - sz2), x + half, y0 + 21 + k * 4, maxi(zf, zf - sz2), &"plank", k)
		for x2 in range(x - half + 2, x + half, 13):
			mass(x2, y0 + 15, mini(zf, zf + sz2), x2 + 1, y0 + 30, maxi(zf, zf + sz2), &"oak", 0)
	for ix in range(x - half - 5, x + half + 6):                      # the tilt
		var u := float(ix - x) / float(half)
		var top := 19.0 + 8.0 * pow(absf(u), 3.0)
		var past := maxi(absi(ix - x) - half, 0)
		var hoop := posmod(ix - x + half, 12) == 0 or past == 5
		for iz in range(-12, 13):
			var q := float(iz) / 12.5
			var y1 := y0 + 28 + int(top * sqrt(1.0 - q * q))
			var low := y0 + 28 + past * 3
			if past == 0 and absi(ix - x) == half and y1 - 2 > low:       # its end laced up, a hole left
				mass(ix, y0 + 18, z + iz, ix, y1 - 2, z + iz, FELT, 1)
			if y1 < low:
				continue
			var from := low if absi(iz) > 9 or past == 0 else maxi(y1 - 3, low)
			mass(ix, from, z + iz, ix, y1, z + iz, &"ligger" if hoop else FELT, 0 if hoop else (ix - x + half) / 12)
			if not hoop and absi(iz) > 9 and from < y0 + 33:              # a woven band along its foot
				mass(ix, from, z + iz, ix, y0 + 32, z + iz, &"rug", 0 if absi(posmod(ix, 8) - 4) > (y0 + 32) - (y0 + 29) else 2)
	for e: int in [-1, 1]:
		for dz in range(-4, 5):
			for dy in range(-4, 5):
				if dz * dz + dy * dy < 18:
					mass(x + e * half, y0 + 38 + dy, z + dz, x + e * half, y0 + 38 + dy, z + dz, &"char", 0)
	if skirt:                                                         # boards let down to the ground
		for x3 in range(x - half, x + half, 6):
			mass(x3, 1 + posmod(x3, 3), z + 10, x3 + 4, y0 + 17, z + 11, &"plank", x3)
			mass(x3, 1, z - 10, x3 + 5, y0 + 17, z - 9, &"plank", x3 + 1)


## A felt round: wall, band, low roof in sewn pieces, the crown ring.
func _round_felt(x: int, y0: int, z: int, r: int, wall: int, rise: int) -> void:
	for iz in range(-r - 2, r + 3):
		for ix in range(-r - 2, r + 3):
			var q := Vector2(ix, iz).length()
			var a := (atan2(float(iz), float(ix)) + PI) / TAU
			if q <= float(r) + 0.2:
				var piece := int(a * 9.0)
				mass(x + ix, y0, z + iz, x + ix, y0 + wall, z + iz, FELT, piece)
				if q > float(r) - 1.2:
					mass(x + ix, y0 + wall / 3, z + iz, x + ix, y0 + wall / 3, z + iz, &"ligger")
					var tri := absi(posmod(int(a * 72.0), 6) - 3)
					mass(x + ix, y0 + wall - 5, z + iz, x + ix, y0 + wall - 1, z + iz, &"rug", 0)
					if tri < 3:
						mass(x + ix, y0 + wall - 4, z + iz, x + ix, y0 + wall - 4 + tri, z + iz, &"rug", 2)
			if q <= float(r) + 2.0:
				var t := 1.0 - q / (float(r) + 2.0)
				var top := y0 + wall + int(round(float(rise) * (1.0 - (1.0 - t) * (1.0 - t) * 0.6 - (1.0 - t) * 0.4)))
				var rope := q > 5.0 and absf(a * 9.0 - round(a * 9.0)) * TAU / 9.0 * q < 0.8
				mass(x + ix, mini(top - 2, y0 + wall + 1) if q <= float(r) else top - 2, z + iz, x + ix, top, z + iz, &"ligger" if rope else FELT, int(a * 9.0) + 1)
	drum(x, z, y0 + wall + rise - 2, y0 + wall + rise + 2, 0.0, 4.6, &"rpaint")
	drum(x, z, y0 + wall + rise + 2, y0 + wall + rise + 3, 0.0, 2.6, &"soot")


## The same round on a cart, its small door inward.
func _ger_cart(x: int, y0: int, z: int, r: int, wall: int, rise: int) -> void:
	for sx: int in [-1, 1]:
		mass(x + sx * (r - 8) - 1, y0 + 9, z - r + 2, x + sx * (r - 8) + 1, y0 + 12, z + r - 2, &"oak", 0)
		for sz: int in [-1, 1]:
			_disc_wheel(x + sx * (r - 8), y0 + 9, z + sz * (r - 1), 9)
	mass(x - r, y0 + 13, z - r + 3, x + r, y0 + 15, z + r - 3, &"oak", 1)
	_round_felt(x, y0 + 16, z, r - 2, wall, rise)
	mass(x - 6, y0 + 16, z - r + 1, x + 6, y0 + 15 + wall - 6, z - r + 5, &"rpaint", 0)


## A horse's tail under a ring, blown along x.
func _tail(x: int, y: int, z: int, long: int, r: float, g: StringName, i := 0, wind := 1.0) -> void:
	for k in long + 1:
		var t := float(k) / float(long)
		var at := Vector2(float(x) + 0.5 + wind * t * t * float(long) * 0.42, float(z) + 0.5)
		var q := r * (0.75 + 0.5 * sin(t * PI)) * (1.0 - t * t * 0.75)
		for iz in range(int(floor(at.y - q)), int(ceil(at.y + q)) + 1):
			for ix in range(int(floor(at.x - q)), int(ceil(at.x + q)) + 1):
				if Vector2(float(ix), float(iz)).distance_to(at) <= q + 0.2 and ix < w and ix >= 0:
					mass(ix, y - k, iz, ix, y - k, iz, g, i)
	for iz2 in range(-int(r) - 1, int(r) + 3):                          # the ring it hangs from
		var half := sqrt(maxf((r + 0.9) * (r + 0.9) - (float(iz2) - 0.5) * (float(iz2) - 0.5), 0.0))
		if half > 0.5:
			mass(x + 1 - int(half + 0.5), y, z + iz2, x + int(half + 0.5), y + 1, z + iz2, &"ochre", 0)


## A slender pole and what it carries: "tail", "white" or "flag".
func _standard(x: int, z: int, y0: int, y1: int, what: String, i := 0) -> void:
	mass(x, y0, z, x + 1, y1, z + 1, &"wood", i)
	mass(x, y1 + 1, z, x + 1, y1 + 4, z + 1, IRON)
	if what == "flag":                                                 # swallow-tailed, the wind in it
		for k in range(2, 23):
			var zz := z + int(round(1.6 * sin(float(k) / 3.4)))
			var half := 7 - k / 5
			for dy in range(-half, half + 1):
				if k > 14 and absi(dy) < (k - 14) / 2 + 1 or x + k >= w:
					continue
				mass(x + k, y1 - 8 + dy, zz, x + k, y1 - 8 + dy, zz + 1, &"rug", i if absi(dy) < half - 1 else 2)
	else:
		_tail(x, y1 - 1, z, 26, 3.0, &"char" if what == "tail" else &"linen", i)


## Felt hung on lances from x0 to x1 (past the run's end it comes in again at the other), low in its middle.
func _screen(x0: int, x1: int, z: int, y0: int, y1: int, low: Callable, wrap := false, fold_w := 4) -> void:
	for x in range(x0, x1 + 1):
		var u := float(x - x0) / float(x1 - x0)
		var ix := posmod(x, w) if wrap else x
		var fold := 1 if posmod(x - x0, fold_w * 2) < fold_w else 0
		var top := y1 - int(round(5.0 * sin(u * PI)))
		var foot: int = low.call(ix)
		mass(ix, foot, z + fold, ix, top, z + fold + 1, FELT, (x - x0) / (fold_w * 2))
		mass(ix, top - 9, z + fold, ix, top - 4, z + fold + 1, &"rug", 1)
		var tri := absi(posmod(x - x0, 10) - 5)
		mass(ix, top - 9, z + fold, ix, top - 9 + tri, z + fold + 1, &"rug", 0)
	for e: int in [x0, x1]:
		var ex := posmod(e, w) if wrap else e
		mass(ex - 1, y0 - 6, z, ex, y1 + 16, z + 1, &"wood", 1)
		mass(ex - 1, y1 + 17, z, ex, y1 + 22, z + 1, IRON)


func _bank_up(z: int, foot0: int, top0: int, top1: int, foot1: int, up: int) -> int:
	if z < foot0 or z > foot1:
		return 0
	if z < top0:
		return up * (z - foot0 + 1) / (top0 - foot0 + 1)
	return up if z <= top1 else up * (foot1 + 1 - z) / (foot1 + 1 - top1)


## Three camps by the seed, so that a long wall never tells its joints: the felt over the joint is the same in all.
func _wall_steppe() -> void:
	_sods(func(_x: int, z: int) -> int: return _bank_up(z, 24, 30, 68, 92, 14) & (-1 if _stormed else -2))   # sods two high: half the edges
	_screen(112, 128 + 22, 42, 14, 60, _bank_foot, true, 4 if _stormed else 8)
	match 0 if _stormed else posmod(sd, 3):
		0: _camp_wagons()
		1: _camp_bales()
		2: _camp_cart()
	door = [cx, 1, 70, 12, 30]


func _bank_foot(_x: int) -> int:
	return 12


## A boarded stand behind the felt, for one who watches.
func _stand(x0: int) -> void:
	for x: int in [x0 + 2, x0 + 19]:
		for z: int in [23, 36]:
			mass(x, -2, z, x + 1, 33, z + 1, &"oak", 0)
		mass(x, 31, 23, x + 1, 32, 37, &"oak", 1)
	for x2 in range(x0 + 1, x0 + 22, 5):
		mass(x2, 33, 22, x2 + 4, 34, 38, &"plank", x2)
	mass(x0, 33, 28, x0 + 21, 33, 30, &"oak", 0)
	for y in range(4, 32, 6):
		mass(x0 + 3, y, 23, x0 + 20, y, 23, &"oak", 1)
	watch = [[x0 + 13, 35, 30]]


## A tilt wagon and a round on its cart, the poles thick over them.
func _camp_wagons() -> void:
	_screen(73, 82, 42, 14, 62, _bank_foot)
	_wagon(47, 14, 48, 26)
	_ger_cart(98, 14, 48, 18, 21, 15)
	for k in 3:
		_shield(33 + k * 14, 14 + 32, 61, 6, [1, 0, 1][k])
	# the poles: a horse-tail for every tent that stands here
	_standard(8, 46, 6, 128, "tail")
	if not _stormed:
		_standard(27, 32, 6, 112, "white")
		_standard(52, 34, 6, 134, "flag", 0)
		_standard(77, 46, 6, 118, "tail", 1)
		_standard(97, 28, 6, 124, "flag", 1)
	_stand(0)


## A round on the left; the rest shut with bales of wool, hides drying over them.
func _camp_bales() -> void:
	_ger_cart(40, 14, 48, 18, 21, 15)
	var tops := [27, 40, 29, 38, 27]                                  # the rows' heights along the bank
	for k in 5:
		var x0 := 58 + k * 11
		_bale(x0, 13, 40, 10, 27, 17 + k % 2, k)
		if int(tops[k]) > 30:
			_bale(x0 - 2, 28, 42, 13, int(tops[k]), 13, k + 1)
	_bale(74, 13, 61, 14, 22, 9, 2)                                    # one rolled down before them
	for x in range(80, 91):                                          # a hide thrown over
		mass(x, 28, 39, x, 29, 57, &"belt", 0)
		mass(x, 19 + absi(x - 85) / 2, 57, x, 28, 58, &"belt", 0)
	# the rack: two pairs of poles and a bar, three hides on it
	for x2: int in [64, 106]:
		for s: int in [-1, 1]:
			for k2 in 7:                                                  # leaning together, a hand at a time
				mass(x2, 6 + k2 * 9, 34 + s * (5 - k2), x2 + 1, 16 + k2 * 9, 35 + s * (5 - k2), &"wood", 1)
	mass(60, 65, 34, 110, 66, 35, &"wood", 2)
	for h3: Array in [[73, 26, 0], [86, 20, 1], [98, 24, 0]]:
		for dy in int(h3[1]) + 1:                                          # broad at the shoulders, a leg at each corner
			var half := 5 if dy > 3 and dy < int(h3[1]) - 4 else 6
			mass(int(h3[0]) - half, 67 - dy, 36, int(h3[0]) + half, 67 - dy, 36, &"belt" if int(h3[2]) == 0 else &"daub", int(h3[2]))
		clear(int(h3[0]) - 2, 67 - int(h3[1]), 36, int(h3[0]) + 2, 69 - int(h3[1]), 36)
	_standard(61, 32, 6, 122, "white")
	_standard(101, 28, 6, 106, "flag", 0)
	_stand(0)


## Wool or felt roped up: one shade, two ropes round it.
func _bale(x0: int, y0: int, z0: int, long: int, y1: int, deep: int, i: int) -> void:
	mass(x0, y0, z0, x0 + long, y1 - 1, z0 + deep, &"linen" if i % 3 != 1 else &"daub", i)
	mass(x0 + 1, y1, z0 + 1, x0 + long - 1, y1, z0 + deep - 1, &"linen" if i % 3 != 1 else &"daub", i)
	for x: int in ([x0 + 2, x0 + long - 3] if y0 > 20 or long > 12 else [x0 + long / 2]):
		mass(x, y0, z0 - 1, x + 1, y1 + 1, z0 + deep + 1, &"rope", 1)


## A low cart tipped on its tail, its shafts in the air; felt on lances, low where the watchman looks out over it, no pole there.
func _camp_cart() -> void:
	for x in range(26, 65):
		var y := 27 + int(floor(float(x - 45) * 0.42))
		mass(x, y, 37, x, y + 2, 59, &"plank", (x - 26) / 7)
		for z: int in [36, 59]:
			mass(x, y, z, x, y + 7, z + 1, &"oak" if posmod(x - 26, 12) < 2 else &"plank", 1)
	mass(44, 25, 33, 46, 28, 63, &"oak", 0)
	for s: int in [-1, 1]:
		_disc_wheel(45, 26, 48 + s * 15, 12)
		_limb(Vector3(58, 33, 48 + s * 9), Vector3(82, 78, 48 + s * 7), 1.7, 1.2, &"wood", 0)
	mass(76, 68, 39, 77, 69, 57, &"wood", 1)                           # the yoke still lashed across them
	_screen(66, 88, 42, 14, 62, _bank_foot, false, 8)
	_screen(88, 112, 42, 14, 50, _bank_foot, false, 8)
	_shield(77, 38, 44, 6, 0)
	_standard(24, 34, 6, 118, "white")
	_standard(36, 30, 6, 136, "tail")
	_standard(61, 34, 6, 124, "flag", 1)
	_stand(88)


func _tower_steppe() -> void:
	_sods(func(x: int, z: int) -> int: return clampi(int((46.0 - Vector2(x - cx, z - cz).length()) * 0.9), 0, 10))
	# a great cart, its load for ballast
	var bed := 10 + 15
	for sx: int in [-1, 1]:
		mass(cx + sx * 16 - 1, 21, cz - 20, cx + sx * 16 + 1, 24, cz + 20, &"oak", 0)
		for sz: int in [-1, 1]:
			_disc_wheel(cx + sx * 16, 10 + 12, cz + sz * 23, 12)
	mass(cx - 27, bed, cz - 19, cx + 27, bed + 3, cz + 19, &"oak", 1)
	for sz2: int in [-1, 1]:
		for k in 2:
			mass(cx - 27, bed + 4 + k * 4, cz + sz2 * 18, cx + 27, bed + 7 + k * 4, cz + sz2 * 18 + 1, &"plank", k)
	for k2 in 7:
		_limb(Vector3(cx - 15 + (k2 % 4) * 9, bed + 8 + (k2 / 4) * 7, cz - 9), Vector3(cx - 15 + (k2 % 4) * 9, bed + 8 + (k2 / 4) * 7, cz + 9), 4.6, 4.2, &"linen" if k2 % 3 == 0 else &"daub", k2)
	# four poles leaning together, laced with crossed withies
	var deck := 112
	var at := func(sx: int, sz: int, y: int) -> Vector3:
		var t := float(y - bed) / float(deck + 34 - bed)
		return Vector3(cx + sx * lerpf(24.0, 11.0, t), y, cz + sz * lerpf(16.5, 11.0, t))
	for sx2: int in [-1, 1]:
		for sz3: int in [-1, 1]:
			_limb(at.call(sx2, sz3, bed), at.call(sx2, sz3, deck + 42), 2.4, 1.8, &"wood", 0)
	for lv in 3:
		var a := bed + 14 + lv * 23
		for s: int in [-1, 1]:
			_limb(at.call(-1, s, a), at.call(1, s, a + 23), 1.2, 1.2, &"wood", 2)
			_limb(at.call(1, s, a), at.call(-1, s, a + 23), 1.2, 1.2, &"wood", 2)
			_limb(at.call(s, -1, a), at.call(s, 1, a + 23), 1.2, 1.2, &"wood", 2)
			_limb(at.call(s, 1, a), at.call(s, -1, a + 23), 1.2, 1.2, &"wood", 2)
			_limb(at.call(-1, s, a + 23), at.call(1, s, a + 23), 1.4, 1.4, &"oak", 0)
			_limb(at.call(s, -1, a + 23), at.call(s, 1, a + 23), 1.4, 1.4, &"oak", 0)
	mass(cx - 20, deck - 3, cz - 20, cx + 20, deck - 2, cz + 20, &"oak", 1)
	for x in range(cx - 21, cx + 21, 6):
		mass(x, deck - 1, cz - 21, x + 4, deck, cz + 21, &"plank", x)
	for s2: int in [-1, 1]:                                          # felt round the stand
		var zf := cz + s2 * 21
		for ix in range(cx - 21, cx + 22):
			var i := posmod(ix, 10) - 5
			mass(ix, deck - 9 + posmod(ix / 5, 2) * 2, zf, ix, deck + 15, zf + 1, FELT, ix / 11)
			mass(ix, deck + 6, zf, ix, deck + 11, zf + 1, &"rug", 1)
			mass(ix, deck + 6, zf, ix, deck + 6 + absi(i), zf + 1, &"rug", 0)
			mass(cx + s2 * 21, deck - 9 + posmod(ix / 5, 2) * 2, ix - cx + cz, cx + s2 * 21 + 1, deck + 15, ix - cx + cz, FELT, ix / 11)
			mass(cx + s2 * 21, deck + 6, ix - cx + cz, cx + s2 * 21 + 1, deck + 11, ix - cx + cz, &"rug", 1)
			mass(cx + s2 * 21, deck + 6, ix - cx + cz, cx + s2 * 21 + 1, deck + 6 + absi(i), ix - cx + cz, &"rug", 0)
	for sx3: int in [-1, 1]:
		for sz4: int in [-1, 1]:
			mass(cx + sx3 * 20 - 1, deck - 4, cz + sz4 * 20 - 1, cx + sx3 * 20 + 1, deck + 17, cz + sz4 * 20 + 1, &"oak", 0)
	# the felt cap, its eave cut in tongues, and the standard through it
	var eave := deck + 33
	for iz in range(-25, 26):
		for ix2 in range(-25, 26):
			var q := Vector2(ix2, iz).length()
			if q > 25.0:
				continue
			var turn := (atan2(float(iz), float(ix2)) + PI) / TAU
			var u := 1.0 - q / 25.0
			var top := eave + int(round(30.0 * (u * 0.55 + u * u * 0.45)))
			var rope := q > 6.0 and absf(turn * 8.0 - round(turn * 8.0)) * TAU / 8.0 * q < 0.9
			mass(cx + ix2, top - 2, cz + iz, cx + ix2, top, cz + iz, &"ligger" if rope else FELT, int(turn * 8.0))
			if q > 23.4:
				mass(cx + ix2, eave - (6 if posmod(int(turn * 48.0), 2) == 0 else 4), cz + iz, cx + ix2, eave, cz + iz, &"rug", 0)
	mass(cx - 12, eave - 1, cz - 12, cx + 12, eave, cz - 10, &"oak", 0)
	mass(cx - 12, eave - 1, cz + 10, cx + 12, eave, cz + 12, &"oak", 0)
	drum(cx, cz, eave + 25, eave + 31, 0.0, 4.6, &"rpaint")
	mass(cx - 1, eave + 28, cz - 1, cx + 1, 212, cz + 1, &"wood", 0)
	mass(cx, 213, cz, cx, 220, cz, IRON)
	_tail(cx - 1, 210, cz - 1, 30, 4.2, &"char")
	for sx4: int in [-1, 1]:                                         # guys to pegs in the turf
		for sz5: int in [-1, 1]:
			_limb(Vector3(cx + sx4 * 21, deck - 2, cz + sz5 * 21), Vector3(cx + sx4 * 32, 7, cz + sz5 * 32), 0.7, 0.7, &"rope", 0)
			mass(cx + sx4 * 32 - 1, -2, cz + sz5 * 32 - 1, cx + sx4 * 32 + 1, 11, cz + sz5 * 32 + 1, &"oak", 0)
	for y in range(bed + 4, deck - 3, 6):                              # rungs up the back
		var p: Vector3 = at.call(0, -1, y)
		mass(cx - 5, y, int(p.z) - 2, cx + 5, y + 1, int(p.z) - 1, &"wood", 2)
	for s3: int in [-1, 1]:
		_limb(at.call(0, -1, bed) + Vector3(s3 * 5, 0, -2), at.call(0, -1, deck - 2) + Vector3(s3 * 5, 0, -2), 1.0, 1.0, &"wood", 1)
	watch = [[cx, deck + 1, cz]]
	door = [cx, 1, cz + 44, 12, 30]


func _gate_steppe() -> void:
	var gap := func(x: int) -> int: return clampi((absi(x - cx) - 31) * 14 / 12, 0, 14)     # the bank falls away to the road
	_sods(func(x: int, z: int) -> int: return mini(_bank_up(z, 32, 38, 76, 100, 14), gap.call(x)))
	var low := func(x: int) -> int: return maxi(int(gap.call(x)) - 2, 0)
	_screen(3, 44, 50, 8, 58, low)
	_screen(w - 44, w - 4, 50, 8, 58, low)
	_ger_cart(w - 26, 14, 60, 16, 19, 13)
	# a stand behind the felt for who watches the road
	for x: int in [9, 34]:
		for z: int in [31, 45]:
			mass(x, -2, z, x + 1, 38, z + 1, &"oak", 0)
		mass(x, 36, 31, x + 1, 37, 46, &"oak", 1)
	for x2 in range(8, 37, 5):
		mass(x2, 38, 30, x2 + 4, 39, 47, &"plank", x2)
	mass(8, 38, 37, 36, 38, 39, &"oak", 0)
	for y in range(5, 36, 6):
		mass(10, y, 31, 34, y, 31, &"oak", 1)
	# the two standards, each a mast on a cairn with its props
	for s: int in [-1, 1]:
		var mx := cx + s * 35
		for k in 40:                                                      # laid up stone by stone
			var a := VoxelVolume.hash3(k, 3, s + 5) * TAU
			var far := 13.0 * (1.0 - float(k) / 46.0)
			var px := mx + int(cos(a) * far)
			var r := 2 + int(VoxelVolume.hash3(k, 4, s + 5) * 2.0)
			if absi(px - cx) - r - 1 > WAY:
				mass(px - r, -2, 56 + int(sin(a) * far) - r, px + r, 2 + k * 16 / 40, 56 + int(sin(a) * far) + r, &"stone", k)
		_limb(Vector3(mx, -4, 56), Vector3(mx, 150, 56), 3.4, 2.6, &"wood", 0)
		_limb(Vector3(mx, 148, 56), Vector3(mx, 200, 56), 1.8, 1.4, &"wood", 2)
		for sz: int in [-1, 1]:
			_limb(Vector3(mx + s * 9, 2, 56 + sz * 24), Vector3(mx, 66, 56 + sz * 2), 2.0, 1.6, &"wood", 1)
		for y2: int in [30, 64, 112, 146]:
			drum(mx, 56, y2, y2 + 4, 0.0, 4.4, &"rope" if y2 != 146 else &"rpaint")
		_tail(mx, 194, 56, 44, 6.4, &"char")
		_tail(mx, 142, 60, 26, 3.4, &"linen", 0, 0.9)
		mass(mx - 1, 200, 55, mx + 1, 204, 57, &"ochre", 0)                # a flame of bronze on it
		mass(mx, 205, 56, mx, 216, 56, &"ochre", 0)
		for q: int in [-1, 1]:
			_limb(Vector3(mx, 203, 56), Vector3(mx + q * 5, 208, 56), 0.9, 0.9, &"ochre")
			_limb(Vector3(mx + q * 5, 208, 56), Vector3(mx + q * 4, 214, 56), 0.9, 0.7, &"ochre")
		_ram_beam(s)
	_skull(Vector3i(cx, 86, 67))
	for s2: int in [-1, 1]:                                            # two lances more, out on the bank
		_standard(cx + s2 * 72, 60, 6, 118 + s2 * 7, "flag" if s2 < 0 else "white", 1)
	# where the wagon that shuts it rolls, and the log it stands against
	for z2: int in [2, 29]:
		mass(cx - 26, -3, z2, w - 1, -1, z2 + 3, &"path", 1)
	mass(w - 5, -3, 2, w - 1, 6, 32, &"logwall", 1)
	# first milk for a guest: a skin on three poles, bowls at a rider's hand
	for v: Vector2 in [Vector2(-8, 4), Vector2(8, 4), Vector2(0, -8)]:
		_limb(Vector3(36 + v.x, -3, 101 + v.y), Vector3(36 - v.x * 0.15, 48, 101 - v.y * 0.15), 1.3, 1.1, &"wood", 0)
	for y3 in range(16, 37):
		var t := float(y3 - 16) / 20.0
		var q2 := 6.0 * sqrt(maxf(1.0 - pow(absf(t - 0.35) / 0.68, 2.0), 0.05))
		for dz in range(-6, 7):
			var hf := q2 * q2 - float(dz * dz)
			if hf >= 0.0:
				mass(36 - int(sqrt(hf)), y3, 101 + dz, 36 + int(sqrt(hf)), y3, 101 + dz, &"belt", 0 if t < 0.8 else 1)
	mass(36, 36, 101, 36, 47, 101, &"rope", 0)
	mass(35, 24, 107, 36, 26, 108, &"linen", 1)
	mass(17, -3, 100, 19, 26, 102, &"oak", 0)
	mass(11, 27, 96, 25, 28, 106, &"plank", 0)
	for b: Array in [[13, 98], [19, 101]]:
		mass(b[0], 29, b[1], int(b[0]) + 4, 31, int(b[1]) + 4, &"linen", 0)
	watch = [[22, 40, 38]]
	door = [cx, 1, 62, WAY * 2 - 12, 60]


## A beam from the one mast up over the way and past the other, its end a ram's horn. `s` the side it curls on.
func _ram_beam(s: int) -> void:
	var z := 62.0 if s > 0 else 50.0
	var a := Vector3(cx - s * 42, 70, z)
	var b := Vector3(cx + s * 35, 110, z)
	for k in 9:
		_limb(a.lerp(b, float(k) / 9.0), a.lerp(b, float(k + 1) / 9.0), 3.6, 3.6, &"rpaint" if k % 3 == 1 else &"freshoak", 0)
	var dir := (b - a).normalized()
	var c := Vector2(b.x + float(s) * absf(dir.y) * 19.0, b.y - absf(dir.x) * 19.0)
	var th := atan2(b.y - c.y, (b.x - c.x) * float(s))
	var last := b
	for k2 in 34:                                                      # round and in, ringed as horn is
		var t := float(k2 + 1) / 34.0
		var ang := th - t * TAU * 1.12
		var r := lerpf(19.0, 7.0, t)
		var p := Vector3(c.x + float(s) * cos(ang) * r, c.y + sin(ang) * r, z + t * 7.0 * (1.0 if s > 0 else 2.0))
		_limb(last, p, lerpf(5.0, 1.6, t), lerpf(5.0, 1.6, t), &"ligger" if k2 % 2 == 0 else &"daub", 2)
		last = p
	for k3 in range(1, 8):                                             # blue rags, one for each who came home
		var at := a.lerp(b, float(k3) / 8.4 + 0.05)
		var long := 9 + int(VoxelVolume.hash3(k3, s + 3, 12) * 12.0)
		var y1 := int(at.y) - 2
		var y0 := maxi(y1 - long, 62)
		var hue: Array = [[&"tunic", 0], [&"paint", 1], [&"bluewash", 1]][k3 % 3]
		mass(int(at.x), y0, int(z) + 2, int(at.x) + 2, y1, int(z) + 3, hue[0], hue[1])
		mass(int(at.x) + 1, y0, int(z) + 2, int(at.x) + 3, y0 + 4, int(z) + 3, hue[0], hue[1])


## An old ram's skull where the beams cross.
func _skull(p: Vector3i) -> void:
	for y in range(-12, 9):
		var half := 6 if y > 1 else (4 if y > -6 else 3)
		mass(p.x - half, p.y + y, p.z - 3, p.x + half - 1, p.y + y, p.z + (3 if y < 5 else 1), &"linen", 0)
	for s: int in [-1, 1]:
		var e := p.x + (2 if s > 0 else -5)
		mass(e, p.y, p.z + 2, e + 2, p.y + 3, p.z + 3, &"char", 0)
		var last := Vector3(p.x + s * 5, p.y + 7, p.z)
		for k in 14:
			var ang := 2.0 - float(k + 1) / 14.0 * 6.0
			var r := lerpf(8.0, 4.5, float(k) / 13.0)
			var q := Vector3(p.x + s * (9.0 + cos(ang) * r), p.y + 2.0 + sin(ang) * r, float(p.z) + float(k) * 0.3)
			_limb(last, q, lerpf(2.6, 1.2, float(k) / 13.0), lerpf(2.5, 1.1, float(k) / 13.0), &"ligger" if k % 2 == 0 else &"daub", 0)
			last = q
	mass(p.x - 1, p.y - 10, p.z + 3, p.x, p.y - 9, p.z + 3, &"char", 0)


## The gate's own wagon, rolled across: boards let down between its wheels, its pole lashed up.
func _shut_steppe() -> void:
	_wagon(cx, 0, 17, 27, true)
	for k in 3:
		_shield(cx - 16 + k * 16, 32, 30, 6, [0, 1, 0][k])
	_limb(Vector3(cx + 25, 15, 17), Vector3(cx + 33, 40, 17), 1.6, 1.4, &"wood", 0)
	door = [cx, 1, 30, WAY * 2 - 6, 50]
	shuts = {"how": "roll", "by": [56, 0, 0]}


func _breach_steppe() -> void:
	_stormed = true
	_wall_steppe()
	breach(48, &"dirt", 9)
	# a burnt tilt's hoops, a wheel off its axle, lances snapped, felt trodden into the bank
	for s: int in [-1, 1]:
		_limb(Vector3(cx + s * 52, 4, 78 + s * 5), Vector3(cx + s * 30, 13, 92), 1.0, 1.0, &"wood", 0)
		for k in 9:
			var a0 := PI * float(k) / 9.0
			var a1 := PI * float(k + 1) / 9.0
			_limb(Vector3(cx + s * 38, 8.0 + sin(a0) * 21.0, 50.0 + cos(a0) * 13.0), Vector3(cx + s * 38, 8.0 + sin(a1) * 21.0, 50.0 + cos(a1) * 13.0), 1.0, 1.0, &"char", 0)
	_disc_wheel(cx - 38, 11, 98, 12)
	for x in range(cx + 28, cx + 52):
		for z in range(80, 102):
			var y := 20
			while y > -1 and not filled(x, y, z):
				y -= 1
			mass(x, y, z, x, y + 1, z, FELT if posmod(x, 12) < 9 else &"rug", 0)
