extends PeopleWalls
## Two peoples' walls (PeopleWalls KITS):
##   canopy     (canopy_kin) living trees in a row, bamboo screens lashed between them; over the screens the sky shows, and over the
##              sky the crowns, and between every two crowns a roof like a boat, its white horns up. Towers: a great tree with such a
##              roof half way up it. The gate: two trees whose boughs cross over the way, shut by a blind of bamboo let down on ropes
##   imperial   the dressed stone wall CultureForms draws, with its portcullis, its breach under repair, and SALVE over the arch

const PIECES := {
	&"wall_canopy": Vector3i(128, 140, 72), &"gate_canopy": Vector3i(168, 222, 112), &"tower_canopy": Vector3i(112, 230, 112), &"shut_canopy": Vector3i(168, 222, 112), &"breach_canopy": Vector3i(128, 140, 124),
	&"wall_imperial": Vector3i(128, 100, 40), &"gate_imperial": Vector3i(128, 176, 112), &"tower_imperial": Vector3i(84, 168, 84), &"shut_imperial": Vector3i(128, 176, 112), &"breach_imperial": Vector3i(128, 100, 96),
}
const CANES := [[&"ligger", 0], [&"hay", 2], [&"freshoak", 2], [&"straw", 0], [&"ligger", 0], [&"turf", 2], [&"hay", 3]]
const LEAF_BY_LIGHT := [2, 0, 1, 3, 4]      # the leaf group's shades, dark to light


# ------------------------------------------------------------------ strokes of the canopy kin

## A living limb, grooved like bark, thinner toward its end.
func limb(a: Vector3, b: Vector3, r0: float, r1: float, i := 0, g := &"trunk") -> void:
	var n := maxi(int(ceil(a.distance_to(b) / 1.5)), 1)
	for k in n + 1:
		var t := float(k) / float(n)
		var p := a.lerp(b, t)
		var r := lerpf(r0, r1, t)
		var m := int(ceil(r)) + 1
		for dz in range(-m, m + 1):
			for dx in range(-m, m + 1):
				var x := int(round(p.x)) + dx
				var z := int(round(p.z)) + dz
				if x < 0 or z < 0 or x >= w or z >= d:
					continue
				var rib := posmod(int((atan2(float(dz), float(dx)) + PI) * 1.75), 2)
				var up := r * r - float(dx * dx + dz * dz) + (r * 0.9 if rib == 1 else 0.3)
				if up < 0.0:
					continue
				var half := int(sqrt(up))
				mass(x, int(p.y) - half, z, x, mini(int(p.y) + half, h - 1), z, g, i + rib)


## The fins a forest tree stands on.
func fins(x: int, z: int, n: int, reach: int, high: int, i: int, turn := 0.3) -> void:
	for k in n:
		var a := turn + TAU * float(k) / float(n)
		for s in reach + 1:
			var t := 1.0 - float(s) / float(reach + 1)
			var px := int(round(float(x) + cos(a) * float(s)))
			var pz := int(round(float(z) + sin(a) * float(s)))
			if px < 1 or pz < 1 or px > w - 2 or pz > d - 2:
				continue
			mass(px - 1, -8, pz - 1, px + 1, int(float(high) * pow(t, 1.7)), pz + 1, &"trunk", i + k)


## A cushion of leaves, flat beneath, light above, in sprays of one shade. Its pattern comes round every 128 voxels and does not
## know the seed, so that a crown cut by the end of a run goes on in the next.
func leaves(c: Vector3i, r: Vector3, dying := false) -> void:
	for z in range(maxi((c.z - int(r.z) - 2) / 2, 0), mini((c.z + int(r.z) + 2) / 2, (d - 1) / 2) + 1):
		for x in range(maxi((c.x - int(r.x) - 2) / 2, 0), mini((c.x + int(r.x) + 2) / 2, (w - 1) / 2) + 1):
			var cell := Vector2i(posmod(x, 64) / 2, z / 2)
			var lump := VoxelVolume.hash3(cell.x, cell.y, 31)
			var q := pow((float(x * 2 - c.x) + 0.5) / r.x, 2.0) + pow((float(z * 2 - c.z) + 0.5) / r.z, 2.0) + (lump - 0.5) * 0.22
			if q >= 1.0:
				continue
			var s := sqrt(1.0 - maxf(q, 0.0))
			var y1 := c.y + int(r.y * s + (lump - 0.5) * 5.0)
			var y0 := c.y - int(r.y * 0.45 * s + VoxelVolume.hash3(cell.x, cell.y, 32) * 4.0)
			var y := y0
			while y <= y1:
				var to := mini((int(floor(float(y) / 4.0)) + 1) * 4 - 1, y1)
				var lit := float(y - c.y) / r.y * 1.9 + 1.4 + VoxelVolume.hash3(cell.x, y / 4, cell.y + 40) * 1.7
				mass(x * 2, y, z * 2, x * 2 + 1, to, z * 2 + 1, &"autumn" if dying else &"leaf", ([2, 2, 0, 0, 1] if dying else LEAF_BY_LIGHT)[clampi(int(lit), 0, 4)])
				y = to + 1


## One cane, 3 by 3, its knots darker, cut aslant.
func cane(x: int, z: int, y0: int, y1: int, k: int) -> void:
	var c: Array = CANES[int(VoxelVolume.hash3(k, 11, sd % 17) * 6.99)]
	mass(x, y0, z, x + 2, y1 - 2, z + 2, c[0], c[1])
	mass(x, y1 - 1, z, x + 1, y1, z + 2, c[0], c[1])
	for y in range(int(VoxelVolume.hash3(k, 12, 5) * 14.0), y1 - 3, 15):
		mass(x, y, z, x + 2, y, z + 2, &"reedthatch", 3)


## A screen of canes along x, a mat behind them, its top ragged.
func screen(x0: int, x1: int, z: int, top: int) -> void:
	mass(x0, -8, z - 2, x1, top - 9, z - 1, &"reedthatch", 1)
	for x in range(x0, x1 - 1, 4):
		cane(x, z, -8, top - int(VoxelVolume.hash3(x, 13, sd % 11) * 6.0), x / 4)


## A rope wound round a trunk.
func bind(x: int, z: int, r: float, y0: int, y1: int, g := &"rope", i := 0) -> void:
	for dz in range(-int(r) - 1, int(r) + 2):
		var wide := r * r - float(dz * dz)
		if wide >= 0.0:
			mass(x - int(sqrt(wide)), y0, z + dz, x + int(sqrt(wide)), y1, z + dz, g, i)


## The roof like a boat, its ridge along x: sagging in the middle, up in a horn at both ends.
func boat_roof(x: int, z: int, long: int, half: int, eave: int, low: int, lift: int, horn := 9) -> void:
	var top := func(u: float, dz: int) -> float:
		var wide := float(half) * (0.84 + 0.16 * absf(u))
		return lerpf(float(low) + float(lift) * pow(absf(u), 2.1), float(eave) + 8.0 * u * u, pow(minf(float(absi(dz)) / wide, 1.0), 0.82))
	for ix in range(x - long, x + long + 1):
		var u := float(ix - x) / float(long)
		var wide2 := int(float(half) * (0.84 + 0.16 * absf(u)))
		for dz in range(-wide2, wide2 + 1):
			var y1 := int(round(float(top.call(u, dz))))
			var y0 := mini(y1 - 3, int(round(float(top.call(u, absi(dz) + 1)))))
			var row := absi(dz) / 5
			mass(ix, y0, z + dz, ix, y1 - (1 if posmod(absi(dz), 5) == 0 else 0), z + dz, &"straw" if row % 3 != 2 else &"reedthatch", int(VoxelVolume.hash3((ix + row * 3) / 6, row, sd % 9) * 2.99) + 1)
		var r := int(round(float(top.call(u, 0))))
		mass(ix, r - 1, z - 2, ix, r + 2, z + 2, &"doak", 0)
	for s: int in [-1, 1]:
		var tip := Vector3(x + s * long, low + lift, z)              # the horns, white, bent up
		limb(tip - Vector3(s * 5, 6, 0), tip + Vector3(s * 3, 5, 0), 2.6, 2.0, 0, &"whitewash")
		limb(tip + Vector3(s * 3, 5, 0), tip + Vector3(s * 4, 5 + horn, 0), 2.0, 1.0, 0, &"whitewash")
		var gx := x + s * (long * 3 / 4)                              # a painted gable set back under it
		for dz2 in range(-half + 5, half - 4):
			var g1 := int(float(top.call(0.75, dz2))) - 3
			for y in range(eave + 1, g1 + 1):
				shade(gx, y, z + dz2, &"rug", [0, 2, 1][posmod(absi(dz2) + y, 12) / 4])


## A breast of matting with the kin's lozenges on it, along x (or along z).
func breast(a0: int, a1: int, at: int, y0: int, high: int, along_z := false) -> void:
	for a in range(a0, a1 + 1):
		for y in range(y0, y0 + high):
			var k := absi(posmod(a - a0, 14) - 7) + absi((y - y0) - high / 2)
			var g: StringName = &"reedthatch"
			var i := 1
			if y - y0 < 2 or y0 + high - y <= 2:
				g = &"doak"
				i = 0
			elif k < 3:
				g = &"ochre"
				i = 0
			elif k < 6:
				g = &"rpaint"
				i = 0
			for t in 2:
				if along_z:
					shade(at + t, y, a, g, i)
				else:
					shade(a, y, at + t, g, i)


## A ladder of rope with cane rungs.
func ladder(x: int, z: int, y0: int, y1: int) -> void:
	for s: int in [-5, 5]:
		mass(x + s, y0, z, x + s, y1, z, &"rope", 0)
	for y in range(y0 + 3, y1, 6):
		mass(x - 5, y, z, x + 5, y + 1, z + 1, &"ligger", 0)


## A cord with a tassel or a bell at its end, from y1 down to y0.
func hung(x: int, z: int, y0: int, y1: int, k: int, bell := false) -> void:
	mass(x, y0 + 5, z, x, y1, z, &"rope", 1)
	if bell:
		mass(x - 1, y0 + 8, z - 1, x + 1, y0 + 9, z + 1, &"ochre", 1)
		mass(x - 2, y0 + 3, z - 2, x + 2, y0 + 7, z + 2, &"ochre", 0)
		mass(x - 3, y0 + 1, z - 3, x + 3, y0 + 2, z + 3, &"ochre", 1)
		mass(x, y0 - 1, z, x, y0, z, &"iron", 0)
	else:
		mass(x - 1, y0 + 7, z - 1, x + 1, y0 + 8, z + 1, &"ochre", 0)
		mass(x - 1, y0, z - 1, x + 1, y0 + 6, z + 1, [&"rpaint", &"tunic", &"ochre"][posmod(k, 3)], 0)


func lantern(x: int, y: int, z: int) -> void:
	mass(x - 2, y, z - 2, x + 2, y + 6, z + 2, &"pane", 0)
	mass(x - 3, y + 7, z - 3, x + 3, y + 8, z + 3, &"ligger", 0)
	mass(x - 2, y - 1, z - 2, x + 2, y - 1, z + 2, &"ligger", 0)


# ------------------------------------------------------------------ canopy kin

## The row of trees and what is lashed between them; `house` is the roofed platform in the middle two's forks.
func _row(house: bool) -> void:
	for j: int in [0, w]:                                          # the crowns stand over the joints of the runs: half here, half there
		leaves(Vector3i(j, 99, 36), Vector3(33, 15, 28))
		leaves(Vector3i(j - 13, 109, 32), Vector3(18, 10, 18))
		leaves(Vector3i(j + 13, 109, 32), Vector3(18, 10, 18))
		leaves(Vector3i(j, 116, 40), Vector3(17, 9, 16))
	screen(0, 35 if house else w - 1, 37, 67)
	if house:
		screen(36, 91, 37, 48)
		screen(92, w - 1, 37, 67)
	for y: int in [16, 42]:                                        # the canes that bind them, end to end
		mass(0, y, 40, w - 1, y + 2, 42, &"freshoak", 1)
		mass(0, y, 32, w - 1, y + 2, 34, &"freshoak", 1)
	for x: int in [16, 48, 80, 112]:
		var i := x / 16
		var lean := (-1.0 if x < cx else 1.0)
		fins(x, 36, 6, 14, 24, i, 0.52)
		if x in [16, 112]:                                          # these bear the crowns
			limb(Vector3(x, -6, 36), Vector3(x + lean * 2, 66, 36), 6.6, 5.4, i)
			limb(Vector3(x + lean * 2, 64, 36), Vector3(x + lean * 12, 96, 30), 4.6, 3.0, i)
			limb(Vector3(x + lean * 2, 64, 36), Vector3(x - lean * 4, 94, 44), 3.8, 2.4, i)
			limb(Vector3(x + lean * 2, 70, 36), Vector3(x + lean * 1, 94, 22), 3.2, 2.0, i)
		else:                                                       # these the house, in their forks
			limb(Vector3(x, -6, 36), Vector3(x, 44, 36), 6.4, 5.8, i)
			if house:
				for z: int in [13, 50]:
					limb(Vector3(x, 40, 36), Vector3(x + lean * 7, 60, z), 4.0, 2.8, i)
					limb(Vector3(x + lean * 7, 60, z), Vector3(x + lean * 8, 86, z), 2.8, 2.2, i)
		for y2: int in [15, 41]:
			bind(x, 36, 8.0, y2, y2 + 4)
	# the walk of the rope-makers: boards on cords, slack between tree and tree
	for x2 in range(0, w, 4):
		var slack := int(round(1.5 - 1.5 * cos(TAU * float(x2 + 2 - 16) / 32.0)))
		mass(x2, 49 - slack, 10, x2 + 3, 50 - slack, 31, &"plank", int(VoxelVolume.hash3(x2, 3, 3) * 97.0))
	for x5 in w:                                                    # and the hand rope along it
		var sag := int(round(1.5 - 1.5 * cos(TAU * float(x5 - 16) / 32.0)))
		mass(x5, 61 - sag, 10, x5, 62 - sag, 10, &"rope", 0)
	for x3 in range(0, w, 16):
		if posmod(x3, 32) == 16:
			mass(x3 - 1, 46, 10, x3 + 1, 64, 11, &"trunk", 1)
			limb(Vector3(x3, 26, 32), Vector3(x3, 47, 13), 2.0, 1.6, 1)
	if not house:
		return
	for x4 in range(37, 91, 6):                                    # the floor, out over the face
		mass(x4, 48, 8, mini(x4 + 5, 91), 50, 54, &"plank", int(VoxelVolume.hash3(x4, 4, 3) * 97.0))
	mass(36, 45, 50, 92, 47, 52, &"doak", 0)
	mass(36, 45, 11, 92, 47, 13, &"doak", 0)
	breast(37, 91, 53, 51, 15)
	breast(40, 53, 36, 51, 13, true)
	breast(40, 53, 91, 51, 13, true)
	mass(36, 84, 12, 92, 86, 14, &"doak", 0)
	mass(36, 84, 49, 92, 86, 51, &"doak", 0)
	mass(39, 84, 12, 41, 86, 51, &"doak", 1)
	mass(87, 84, 12, 89, 86, 51, &"doak", 1)
	boat_roof(cx, 32, 29, 28, 85, 99, 24, 7)
	for k: int in [-1, 0, 1]:
		hung(cx + k * 15, 51, 70 + absi(k) * 3, 85, k + 1)


func _wall_canopy() -> void:
	_row(true)
	watch = [[cx, 51, 24]]
	door = [cx, 1, 40, 12, 30]


func _tower_canopy() -> void:
	var y := 88
	# the great tree
	fins(cx, cz, 8, 54, 70, 1, 0.2)                                  # its fins stand out through the ring of canes
	limb(Vector3(cx, -6, cz), Vector3(cx - 3, 80, cz), 14.0, 10.5, 0)
	limb(Vector3(cx - 3, 80, cz), Vector3(cx + 1, 182, cz - 1), 10.5, 7.5, 0)
	for k in 7:
		var a := TAU * float(k) / 7.0 + 0.5
		limb(Vector3(cx + 1, 172 + (k % 3) * 5, cz - 1), Vector3(cx + cos(a) * 33.0, 203, cz + sin(a) * 31.0), 4.6, 2.4, k)
	leaves(Vector3i(cx, 204, cz), Vector3(50, 12, 48))
	leaves(Vector3i(cx - 20, 213, cz + 8), Vector3(26, 9, 26))
	leaves(Vector3i(cx + 18, 216, cz - 6), Vector3(28, 11, 26))
	# a ring of canes about its foot, open to the town
	for k2 in 62:
		var a2 := TAU * float(k2) / 62.0
		if absf(angle_difference(a2, -PI / 2.0)) < 0.34:
			continue
		var p := Vector2(cx + cos(a2) * 41.0, cz + sin(a2) * 41.0)
		var p2 := Vector2(cx + cos(a2) * 39.0, cz + sin(a2) * 39.0)
		mass(int(p2.x) - 2, -8, int(p2.y) - 2, int(p2.x) + 2, 52, int(p2.y) + 2, &"reedthatch", 1)
		cane(int(p.x) - 1, int(p.y) - 1, -8, 67 - int(VoxelVolume.hash3(k2, 14, sd % 7) * 13.0), k2)
		for y2: int in [42]:
			mass(int(round(cx + cos(a2) * 43.0)) - 2, y2, int(round(cz + sin(a2) * 43.0)) - 2, int(round(cx + cos(a2) * 43.0)) + 2, y2 + 2, int(round(cz + sin(a2) * 43.0)) + 2, &"freshoak", 1)
	# the floor half way up, on its braces
	for k3 in 8:
		var a3 := TAU * float(k3) / 8.0 + 0.39
		limb(Vector3(cx + cos(a3) * 9.0, 58, cz + sin(a3) * 9.0), Vector3(cx + cos(a3) * 35.0, y - 3, cz + sin(a3) * 35.0), 3.0, 2.4, k3)
	for iz in range(-39, 40):
		var wide := int(sqrt(39.5 * 39.5 - float(iz * iz)))
		mass(cx - wide, y - 3, cz + iz, cx + wide, y - 2, cz + iz, &"doak", 0)
		mass(cx - wide, y - 1, cz + iz, cx + wide, y, cz + iz, &"plank", int(VoxelVolume.hash3(iz / 6 + 20, 3, 3) * 97.0))
	for k4 in 48:                                                   # its breast of matting
		var a4 := TAU * float(k4) / 48.0
		if absf(angle_difference(a4, -PI / 2.0)) < 0.2:
			continue
		var q := Vector2i(int(round(cx + cos(a4) * 37.5)), int(round(cz + sin(a4) * 37.5)))
		mass(q.x - 2, y + 1, q.y - 2, q.x + 2, y + 12, q.y + 2, &"rpaint" if k4 % 4 == 0 else &"reedthatch", 1)
		mass(q.x - 2, y + 13, q.y - 2, q.x + 2, y + 14, q.y + 2, &"doak", 0)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			mass(cx + sx * 27 - 2, y, cz + sz * 23 - 2, cx + sx * 27 + 2, y + 36, cz + sz * 23 + 2, &"trunk", 1)
		mass(cx - 40, y + 34, cz + sx * 23 - 2, cx + 40, y + 36, cz + sx * 23 + 2, &"doak", 0)
		mass(cx + sx * 27 - 2, y + 34, cz - 30, cx + sx * 27 + 2, y + 36, cz + 30, &"doak", 1)
	boat_roof(cx, cz, 48, 36, y + 35, y + 50, 32, 10)
	ladder(cx, cz - 40, 0, y)
	# the log drum the watch beats, and a light
	mass(cx - 22, y + 24, cz + 30, cx - 22, y + 34, cz + 30, &"rope", 0)
	mass(cx + 2, y + 24, cz + 30, cx + 2, y + 34, cz + 30, &"rope", 0)
	mass(cx - 22, y + 33, cz + 23, cx - 22, y + 34, cz + 30, &"doak", 0)
	mass(cx + 2, y + 33, cz + 23, cx + 2, y + 34, cz + 30, &"doak", 0)
	limb(Vector3(cx - 26, y + 21, cz + 30), Vector3(cx + 6, y + 21, cz + 30), 4.0, 4.0, 0, &"freshoak")
	mass(cx - 18, y + 21, cz + 33, cx - 2, y + 22, cz + 35, &"char", 0)
	mass(cx + 27, y + 24, cz + 27, cx + 27, y + 34, cz + 27, &"rope", 0)
	lantern(cx + 27, y + 15, cz + 28)
	watch = [[cx + 19, y + 1, cz + 15]]
	door = [cx, 1, cz + 41, 12, 30]


func _gate_canopy() -> void:
	var fl := 114
	for s: int in [-1, 1]:
		var x := cx + s * 47
		leaves(Vector3i(cx + s * 57, 130, cz), Vector3(28, 15, 42))
		leaves(Vector3i(cx + s * 66, 147, cz - 6), Vector3(19, 13, 28))
		leaves(Vector3i(cx + s * 60, 139, cz + 24), Vector3(18, 9, 16))
		fins(x, cz, 8, 19, 36, 2 + s, 0.2)
		limb(Vector3(x, -6, cz), Vector3(x + s * 2, 74, cz), 11.5, 9.0, 1 + s)
		limb(Vector3(x + s * 2, 70, cz), Vector3(x + s * 9, 128, cz), 7.0, 4.0, 1 + s)      # one bough up into its crown
		limb(Vector3(x + s * 4, 94, cz), Vector3(x + s * 6, 134, cz - 18), 3.6, 2.4, s)
		limb(Vector3(x + s * 4, 94, cz), Vector3(x + s * 6, 132, cz + 18), 3.6, 2.4, s)
		var zb := cz + s * 5                                          # and one over the way, past the other's
		limb(Vector3(x + s, 68, cz), Vector3(cx + s * 37, 88, zb), 9.0, 8.0, 1 + s)
		limb(Vector3(cx + s * 37, 88, zb), Vector3(cx + s * 16, 102, zb), 8.0, 6.6, 1 + s)
		limb(Vector3(cx + s * 16, 102, zb), Vector3(cx - s * 24, 107, zb), 6.6, 4.0, 1 + s)
		for z: int in [cz - 24, cz + 22]:                              # the house's own posts, out of the same boughs
			limb(Vector3(cx + s * 38, 88, cz), Vector3(cx + s * 30, 112, z), 4.0, 3.2, s)
			limb(Vector3(cx + s * 30, 112, z), Vector3(cx + s * 30, 150, z), 3.0, 2.4, s)
		bind(x, cz, 13.4, 52, 57)
		bind(x, cz, 13.4, 14, 18)
		_carved_post(cx + s * 33, cz + 7, 84)
		var x0 := 0 if s < 0 else x + 8                               # to the neighbours' screens
		screen(x0, x0 + 28, cz + 1, 67)
		for y: int in [16, 42]:
			mass(x0, y, cz + 4, x0 + 28, y + 2, cz + 6, &"freshoak", 1)
		limb(Vector3(x, 66, cz + 8), Vector3(x + s * 3, 70, cz + 25), 2.0, 1.6, 0)      # a light on either tree
		mass(x + s * 3, 58, cz + 25, x + s * 3, 70, cz + 25, &"rope", 0)
		lantern(x + s * 3, 50, cz + 25)
	bind(cx, cz, 11.0, 98, 111, &"rope", 1)                          # where the boughs cross they are bound
	for x2 in range(cx - 36, cx + 36, 6):
		mass(x2, fl - 1, cz - 28, x2 + 5, fl, cz + 28, &"plank", int(VoxelVolume.hash3(x2, 4, 3) * 97.0))
	for z2: int in [cz - 25, cz, cz + 24]:
		mass(cx - 36, fl - 5, z2 - 1, cx + 36, fl - 2, z2 + 1, &"doak", 0)
	breast(cx - 36, cx + 35, cz + 27, fl + 1, 16)
	breast(cz - 6, cz + 26, cx - 36, fl + 1, 14, true)
	breast(cz - 6, cz + 26, cx + 34, fl + 1, 14, true)
	for z3: int in [cz - 24, cz + 22]:
		mass(cx - 36, 148, z3 - 1, cx + 36, 150, z3 + 1, &"doak", 0)
	for x3: int in [cx - 30, cx + 30]:
		mass(x3 - 1, 148, cz - 28, x3 + 1, 150, cz + 28, &"doak", 1)
	boat_roof(cx, cz, 43, 34, 149, 164, 36, 11)
	ladder(cx + 34, cz - 29, 0, fl)
	# the blind, rolled up under its beam
	mass(cx - 40, 84, cz + 5, cx + 40, 88, cz + 9, &"doak", 0)
	for dz in range(-7, 8):
		var tall := int(sqrt(52.0 - float(dz * dz)))
		for y2 in range(75 - tall, 75 + tall + 1):
			var turn := int((atan2(float(y2 - 75), float(dz)) + PI) * 2.6)
			mass(cx - 29, y2, cz + 7 + dz, cx + 28, y2, cz + 7 + dz, &"ligger" if turn % 2 == 0 else &"hay", 0 if turn % 2 == 0 else 3)
	for x4: int in [cx - 21, cx, cx + 20]:
		for dz2 in range(-8, 9):
			var t2 := int(sqrt(70.0 - float(dz2 * dz2)))
			mass(x4 - 1, 75 - t2, cz + 7 + dz2, x4 + 1, mini(75 + t2, 84), cz + 7 + dz2, &"rope", 0)
	way(0, d - 1, &"trunk", false)
	# what greets a rider: tassels, and bells his lance may ring, the greatest in the middle
	for k in range(-2, 3):
		var low: int = [66, 78, 90][absi(k)]
		hung(cx + k * 13, cz + 26, low, fl - 2, k + 2, k % 2 == 0)
	watch = [[cx, fl + 1, cz + 8]]
	door = [cx, 1, cz + 10, WAY * 2 - 12, 60]


## A post of guardians one over another, painted.
func _carved_post(x: int, z: int, top: int) -> void:
	mass(x - 4, -8, z - 4, x + 4, top, z + 4, &"freshoak", 1)
	var k := 0
	for y in range(4, top - 16, 20):
		mass(x - 4, y, z - 4, x + 4, y + 1, z + 5, &"rpaint", 0)
		mass(x - 4, y + 2, z + 5, x + 4, y + 3, z + 5, &"ochre", 0)
		mass(x - 3, y + 5, z + 5, x + 3, y + 6, z + 5, &"rpaint" if k % 2 == 0 else &"whitewash", 0)      # a mouth
		mass(x - 1, y + 8, z + 5, x + 1, y + 13, z + 6, &"freshoak", 2)                                     # a nose
		for s: int in [-3, 3]:
			mass(x + s - 1, y + 11, z + 5, x + s + 1, y + 13, z + 5, &"whitewash", 0)
			mass(x + s, y + 11, z + 5, x + s, y + 12, z + 5, &"char", 0)
		mass(x - 4, y + 15, z + 5, x + 4, y + 17, z + 6, &"doak", 0)                                         # a brow
		k += 1


## The blind let down: canes as thick as an arm, one over another, on three ropes.
func _shut_canopy() -> void:
	for k in range(0, 17):
		var y := k * 4
		var i := int(VoxelVolume.hash3(k, 6, sd % 7) * 4.99)
		mass(cx - WAY, y, cz + 5 + k % 2, cx + WAY - 1, y + 3, cz + 8 + k % 2, CANES[i][0], CANES[i][1])
		for n in range(cx - WAY + 5 + (k * 11) % 17, cx + WAY - 1, 18):
			mass(n, y, cz + 5 + k % 2, n, y + 3, cz + 8 + k % 2, &"reedthatch", 3)
	for x: int in [cx - 21, cx, cx + 20]:
		mass(x - 1, 0, cz + 10, x + 1, WAY_H + 2, cz + 10, &"rope", 0)
	door = [cx, 1, cz + 10, WAY * 2 - 6, 60]
	shut = {"how": "lift", "by": WAY_H, "roll": [75, cz + 7, 7]}


func _breach_canopy() -> void:
	_row(false)
	breach(36, &"path", 7)
	# the tree they felled across the ditch, its stump, its crown browning
	limb(Vector3(cx + 34, -6, 36), Vector3(cx + 34, 13, 36), 7.0, 6.4, 0)
	mass(cx + 30, 14, 32, cx + 38, 14, 40, &"freshoak", 2)
	limb(Vector3(cx + 35, 17, 46), Vector3(cx + 40, 11, 88), 6.4, 4.8, 0)
	bind(cx + 36, 45, 5.0, 13, 21, &"freshoak", 2)
	var tips: Array[Vector3i] = [Vector3i(56, 24, 98), Vector3i(48, 30, 108), Vector3i(36, 24, 114), Vector3i(27, 10, 100), Vector3i(55, 8, 112), Vector3i(42, 9, 110)]
	for k in tips.size():
		var e := Vector3i(cx + tips[k].x, tips[k].y, tips[k].z)
		limb(Vector3(cx + 40, 11, 86), Vector3(e.x, e.y, e.z), 3.2, 1.6, k)
		leaves(e, Vector3(10, 7, 9), k in [2, 5])
	# the house that stood in its fork, come down whole on the other side; torn canes
	boat_roof(cx - 45, 82, 16, 19, 2, 15, 13, 5)
	for k2 in 6:
		var foot := Vector3(cx - 30 - k2 * 5, 2, 50 + k2 * 3)
		rod(foot, foot + Vector3(-10 + k2 * 3, 14 + k2 * 5, -9), 1.3, &"ligger")
	door = [cx, 1, 40, 12, 30]


# ------------------------------------------------------------------ imperial

## Every block of a stuff in one shade, where it was laid voxel by voxel; up to the height `to`.
func _settle(g: StringName, long: int, high: int, to: int) -> void:
	var ids: Array = pal.groups[g]
	var data := vol.get_data()
	var last := mini((to + Y0 + 1) * w * d, data.size())
	for id: int in ids:
		var at := data.find(id, 0)
		while at >= 0 and at < last:
			var y := at / (w * d)
			var z := at % (w * d) / w
			var x := at % w
			var row := y / high
			vol.set_voxel(x, y, z, int(ids[int(VoxelVolume.hash3((x + z + row * 5) / long, row, 17) * 0.999 * float(ids.size()))]))
			at = data.find(id, at + 1)

func _wall_imperial() -> void:
	_wall_ashlar()
	_settle(&"whitewash", 16, 8, h)
	watch = [[cx, 75, 18]]


func _tower_imperial() -> void:
	_tower_square()
	_settle(&"whitewash", 9, 8, h)
	_settle(&"ashlar", 15, 7, 9)
	_settle(&"rpaint", 200, 200, h)
	clear(12, 122, 12, w - 13, 140, d - 13)                          # a walk round within the merlons, the tiled roof smaller
	mass(12, 121, 12, w - 13, 121, d - 13, &"slab", 0)
	for iz in range(26, d - 26):
		for ix in range(26, w - 26):
			var up := mini(mini(ix - 26, w - 27 - ix), mini(iz - 26, d - 27 - iz))
			var on_x := mini(ix - 26, w - 27 - ix) > up
			mass(ix, 122, iz, ix, 128, iz, &"ashlar", 0)
			mass(ix, 129, iz, ix, 130 + up * 2 / 3, iz, &"tile", 2 if posmod(ix if on_x else iz, 5) < 2 else 0)
	watch = [[cx, 122, d - 19], [cx, 122, 18]]


func _gate_imperial() -> void:
	_gate_ashlar()
	_settle(&"whitewash", 11, 8, h)
	_settle(&"rpaint", 200, 200, h)
	# the arch sprung higher: a loaded cart passes at its sides too
	for ix in range(cx - 26, cx + 26):
		var crown := _spring(ix)
		clear(ix, -8, 26, ix, crown - 1, 84)
		for z: int in [32, 33, 77, 78, 79]:
			mass(ix, crown, z, ix, crown + 6, z, &"whitewash", posmod(int((atan2(float(crown - 50), float(ix - cx)) + PI) * 8.0), 2))
	for iz in range(26, 85):                                        # the passage faced, where the towers' cores would show
		for y in range(-8, 52):
			stone(cx - 27, y, iz, &"ashlar", iz, 8, 22)
			stone(cx + 26, y, iz, &"ashlar", iz, 8, 22)
	for x in range(cx - 22, cx + 22, 7):                              # the portcullis' teeth, waiting in their slot
		mass(x, 62, 58, x + 2, _spring(x) + 1, 60, &"iron", 0)
		mass(x + 1, 60, 59, x + 1, 61, 59, &"iron", 0)
	# SALVE, in red on white over the arch: be greeted
	mass(cx - 24, 98, 77, cx + 23, 120, 80, &"whitewash", 0)
	mass(cx - 26, 119, 76, cx + 25, 122, 82, &"ashlar", 3)
	mass(cx - 26, 98, 79, cx + 25, 100, 82, &"ashlar", 3)
	var glyphs := ["01110,10001,10000,01110,00001,10001,01110", "01110,10001,10001,11111,10001,10001,10001", "10000,10000,10000,10000,10000,10000,11111",
		"10001,10001,10001,10001,01010,01010,00100", "11111,10000,10000,11110,10000,10000,11111"]
	for n in 5:
		var rows: PackedStringArray = String(glyphs[n]).split(",")
		for r in 7:
			for c in 5:
				if rows[r][c] == "1":
					var gx := cx - 22 + n * 9 + c + (1 if c > 2 else 0)
					mass(gx, 116 - r * 2 - 1, 81, gx + (1 if c == 2 else 0), 116 - r * 2, 81, &"rpaint", 0)
	# two lamps that are never let go out
	for s: int in [-1, 1]:
		var lx := cx + s * 31
		mass(lx - 1, 40, 84, lx + 1, 42, 90, &"iron", 0)
		mass(lx - 1, 34, 84, lx + 1, 39, 86, &"iron", 0)
		mass(lx - 3, 43, 87, lx + 3, 45, 93, &"ochre", 1)
		mass(lx - 4, 46, 86, lx + 4, 47, 94, &"ochre", 0)
		mass(lx - 2, 48, 88, lx + 2, 50, 92, &"ember", 0)
		mass(lx - 1, 51, 89, lx + 1, 54, 91, &"lamp", 0)
	# the milestone, its figures cut in red
	bind(cx + 40, 99, 7.0, -8, 3, &"ashlar", 0)
	bind(cx + 40, 99, 5.0, 4, 32, &"whitewash", 1)
	bind(cx + 40, 99, 5.6, 33, 35, &"ashlar", 3)
	for y2: int in [14, 26]:
		mass(cx + 37, y2, 104, cx + 43, y2, 104, &"rpaint", 0)
	for x2: int in [cx + 38, cx + 40, cx + 42]:
		mass(x2, 16, 104, x2, 23, 104, &"rpaint", 0)
	watch = [[cx, 99, 56]]


## The underside of the imperial arch over column x.
func _spring(x: int) -> int:
	var q := (float(x - cx) + 0.5) / 26.0
	return 50 + int(round(sqrt(maxf(1.0 - q * q, 0.0)) * 20.0))


## A portcullis of oak sheathed with iron straps, bronze at every crossing.
func _shut_imperial() -> void:
	for x in range(cx - 26, cx + 26):
		var top := _spring(x) - 1
		var bar := posmod(x - cx + 26, 8)
		mass(x, 4 if bar in [2, 3, 4, 5] else 6, 57, x, top, 59, &"oak", (x - cx + 26) / 8)
		if bar in [3, 4]:
			mass(x, 0, 57, x, top, 60, &"iron", 0)
	for y in range(8, 64, 12):
		for x2 in range(cx - 26, cx + 26):
			if y + 2 < _spring(x2):
				mass(x2, y, 60, x2, y + 2, 60, &"iron", 1)
				if posmod(x2 - cx + 26, 8) in [3, 4]:
					mass(x2, y, 61, x2, y + 2, 61, &"ochre", 0)
	door = [cx, 1, 61, 46, 58]
	shut = {"how": "lift", "by": 60}


## Broken, and already being mended by the book: a scaffold, a sheer-legs, new blocks in rows.
func _breach_imperial() -> void:
	_wall_ashlar()
	_settle(&"whitewash", 16, 8, h)
	breach(20, &"found", 9)
	for k in 9:                                                       # dressed blocks as they fell
		var s := -1 if k % 2 == 0 else 1
		var bx := cx + s * (33 + int(VoxelVolume.hash3(k, 5, sd % 11) * 20.0))
		var bz := 38 + int(VoxelVolume.hash3(k, 6, sd % 11) * 38.0)
		mass(bx - 6, 0, bz, bx + 6, 7 + k % 3, bz + 7, &"ashlar", k)
	for n in 3:                                                       # the new ones, squared, stacked in their courses
		for m in 4 - n:
			mass(cx + 34 + n * 3 + m * 7, n * 6, 82, cx + 39 + n * 3 + m * 7, n * 6 + 5, 91, &"whitewash", n + m)
	for x: int in [6, 24]:                                            # a scaffold on the face still standing
		for z: int in [36, 48]:
			mass(x, -6, z, x + 2, 82, z + 2, &"freshoak", 0)
		for y: int in [30, 60]:
			mass(x, y, 30, x + 2, y + 2, 52, &"freshoak", 1)
	for y2: int in [33, 63]:
		for z2 in range(36, 51, 5):
			mass(2, y2, z2, 31, y2 + 1, z2 + 3, &"plank", z2)
	mass(4, 80, 48, 28, 81, 50, &"freshoak", 1)
	mass(10, 35, 40, 19, 40, 45, &"brick", 0)
	door = [cx, 1, 30, 12, 30]
