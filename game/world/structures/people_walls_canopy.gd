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


# ------------------------------------------------------------------ strokes of the canopy kin

## A living limb, thinner toward its end, its bark in long strips. Hewn in cells of 2 to 4 voxels where it is stout: the mesh
## joins faces along a layer, and none that stands in a corner's shade, so a fine round costs far more than it shows.
func limb(a: Vector3, b: Vector3, r0: float, r1: float, i := 0, g := &"trunk") -> void:
	var big := maxf(r0, r1)
	var c := 4 if big > 2.9 else (3 if big > 2.5 else (2 if big > 2.1 else 1))
	if g != &"trunk":
		c = 2 if big > 3.9 else 1
	var n := maxi(int(ceil(a.distance_to(b) / 1.5)), 1)
	for k in n + 1:
		var t := float(k) / float(n)
		var p := a.lerp(b, t)
		if c > 1:                                                      # moved a whole cell at a time: long clean strips, few steps
			p = Vector3(round(p.x / float(c)) * float(c), round(p.y / float(c)) * float(c), round(p.z / float(c)) * float(c))
		var r := lerpf(r0, r1, t)
		for zc in range(int(floor((p.z - r) / float(c))), int(floor((p.z + r) / float(c))) + 1):
			for xc in range(int(floor((p.x - r) / float(c))), int(floor((p.x + r) / float(c))) + 1):
				var dx := (float(xc) + 0.5) * float(c) - 0.5 - p.x
				var dz := (float(zc) + 0.5) * float(c) - 0.5 - p.z
				var up := r * r + 0.3 - dx * dx - dz * dz
				if up < 0.0 or xc < 0 or zc < 0 or xc * c >= w or zc * c >= d:
					continue
				var half := int(ceil(sqrt(up) / float(c))) * c if c > 1 and up > 1.0 else int(sqrt(up))
				var strip := posmod(int((atan2(dz, dx) + PI) * 0.64 + 0.5), 2) if maxf(absf(dx), absf(dz)) > 3.0 and big > 5.0 else 0
				mass(xc * c, int(p.y) - half, zc * c, xc * c + c - 1, mini(int(p.y) + half - (1 if c > 1 else 0), h - 1), zc * c + c - 1, g, i + strip)


## The fins a forest tree stands on.
func fins(x: int, z: int, n: int, reach: int, high: int, i: int, turn := 0.3) -> void:
	for k in n:
		var a := turn + TAU * float(k) / float(n)
		for s in range(0, reach + 1, 2):
			var t := 1.0 - float(s) / float(reach + 1)
			var px := int(round(float(x) + cos(a) * float(s))) / 4 * 4
			var pz := int(round(float(z) + sin(a) * float(s))) / 4 * 4
			if px < 0 or pz < 0 or px > w - 4 or pz > d - 4:
				continue
			if not filled(px, int(float(high) * pow(t, 1.7)), pz):
				mass(px, -8, pz, px + 3, int(float(high) * pow(t, 1.7)), pz + 3, &"trunk", i)


## A cushion of leaves in sprays 4 voxels wide, light above. What lies in its shade is moss, which does not sway: leaves that do are
## never joined in the mesh, and a whole crown of them costs more than the wall under it. Its pattern comes round every 128 voxels
## and does not know the seed, so that a crown cut by the end of a run goes on in the next.
func leaves(c: Vector3i, r: Vector3, dying := false) -> void:
	for z in range(maxi((c.z - int(r.z) - 2) / 4, 0), mini((c.z + int(r.z) + 2) / 4, (d - 1) / 4) + 1):
		for x in range(maxi((c.x - int(r.x) - 2) / 4, 0), mini((c.x + int(r.x) + 2) / 4, (w - 1) / 4) + 1):
			var lump := VoxelVolume.hash3(posmod(x, 32) / 2, z / 2, 31)
			var q := pow((float(x * 4 - c.x) + 1.5) / r.x, 2.0) + pow((float(z * 4 - c.z) + 1.5) / r.z, 2.0) + (lump - 0.5) * 0.05
			if q >= 1.0:
				continue
			var s := sqrt(1.0 - maxf(q, 0.0))
			var y1 := (c.y + int(r.y * s + (lump - 0.5) * 3.0)) / 3 * 3 + 2
			var y0 := mini((c.y - int(r.y * 0.45 * s)) / 4 * 4, y1 - 3)
			var bright := VoxelVolume.hash3(posmod(x, 32), 7, z)
			if dying:
				mass(x * 4, y0, z * 4, x * 4 + 3, y1, z * 4 + 3, &"autumn", [2, 0, 0, 1][int(bright * 3.99)])
				continue
			mass(x * 4, y0, z * 4, x * 4 + 3, y1, z * 4 + 3, &"moss", 0 if s < 0.45 else 1)
			mass(x * 4, y0, z * 4, x * 4 + 3, mini(y0 + 3, y1), z * 4 + 3, &"moss", 0)
			if s > 0.4 and bright > 0.8:                                   # the sprays the sun is on
				mass(x * 4, y1, z * 4, x * 4 + 3, y1, z * 4 + 3, &"leaf", 3 if bright < 0.95 else 4)
			else:
				mass(x * 4, y1 - 1, z * 4, x * 4 + 3, y1, z * 4 + 3, &"moss", 2 if s > 0.4 and bright > 0.3 else 1)


## A screen of canes along x (or along z), shoulder to shoulder, every fourth one set forward (toward `out`), a mat behind them;
## its top ragged, cut aslant, the canes' knots darker.
func screen(a0: int, a1: int, at: int, top: int, along_z := false, out := 1, rough := 6.0) -> void:
	_slab(a0, a1, at - out * 2, at - out, -8, top - 9, along_z, &"reedthatch", 1)
	for a in range(a0, a1 + 1, 4):
		var k := a / 4
		var c: Array = CANES[int(VoxelVolume.hash3(k, 11, sd % 17) * 6.99)]
		var y1 := top - int(VoxelVolume.hash3(a, 13, sd % 11) * rough)
		var face := at + out * (2 if k % 4 == 0 else 1)
		var end := mini(a + 3, a1)
		_slab(a, end, at, face, -8, y1 - 2, along_z, c[0], c[1])
		_slab(a, mini(a + 1, end), at, face, y1 - 1, y1, along_z, c[0], c[1])
		for y in range(int(VoxelVolume.hash3(k, 12, 5) * 26.0), y1 - 3, 30):
			_slab(a, end, face, face, y, y, along_z, &"reedthatch", 3)


## A block `a0..a1` long and `b0..b1` deep, along x or along z.
func _slab(a0: int, a1: int, b0: int, b1: int, y0: int, y1: int, along_z: bool, g: StringName, i: int) -> void:
	if along_z:
		mass(mini(b0, b1), y0, a0, maxi(b0, b1), y1, a1, g, i)
	else:
		mass(a0, y0, mini(b0, b1), a1, y1, maxi(b0, b1), g, i)


## A rope wound round a trunk.
func bind(x: int, z: int, r: float, y0: int, y1: int, g := &"rope", i := 0) -> void:
	var out := int(r)
	var cut := 2 if out < 8 else 4
	mass(x - out, y0, z - out + cut, x + out, y1, z + out - cut, g, i)
	mass(x - out + cut, y0, z - out, x + out - cut, y1, z + out, g, i)


## The roof like a boat, its ridge along x: sagging in the middle, up in a horn at both ends.
func boat_roof(x: int, z: int, long: int, half: int, eave: int, low: int, lift: int, horn := 9) -> void:
	var top := func(u: float, dz: int) -> float:
		var wide := float(half) * (0.84 + 0.16 * absf(u))
		return lerpf(float(low) + float(lift) * pow(absf(u), 2.1), float(eave) + 8.0 * u * u, pow(minf(float(absi(dz)) / wide, 1.0), 0.82))
	var wide_b := 7 if long > 35 else 6
	for ix in range(x - long, x + long + 1):
		var bundle := int(round(float(ix - x) / float(wide_b)))
		var u := clampf(float(bundle * wide_b) / float(long), -1.0, 1.0)
		var inner := u - signf(u) * minf(float(wide_b) / float(long), absf(u))       # the bundle next to it toward the middle: no gap between them
		var wide2 := int(float(half) * (0.84 + 0.16 * absf(u)))
		for dz in range(-wide2, wide2 + 1):
			var lay := absi(dz) / 5 * 5                                   # laid in courses five deep
			var y1 := int(round(float(top.call(u, lay))))
			var y0 := mini(mini(y1 - 3, int(round(float(top.call(u, lay + 5))))), int(round(float(top.call(inner, lay)))) - 1)
			if absi(ix - x) <= long * 3 / 4:                               # between its gables a flat ceiling under it
				y0 = mini(y0, eave + 3)
			var row := absi(dz) / 10
			mass(ix, y0, z + dz, ix, y1, z + dz, &"straw" if row % 3 != 2 else &"reedthatch", int(VoxelVolume.hash3(bundle / 3, row, sd % 9) * 2.99) + 1)
		var r := int(round(float(top.call(u, 0))))
		if absi(ix - x) < long - 4:
			mass(ix, mini(r - 1, int(round(float(top.call(inner, 0))))), z - 2, ix, r + 2, z + 2, &"doak", 0)
	for s: int in [-1, 1]:
		var tip := Vector3(x + s * long, low + lift + 1, z)          # the horns, white, bent up
		limb(tip - Vector3(s * 6, 7, 0), tip + Vector3(s * 3, 5, 0), 3.9, 2.2, 0, &"whitewash")
		limb(tip + Vector3(s * 3, 5, 0), tip + Vector3(s * 4, 5 + horn, 0), 2.2, 1.0, 0, &"whitewash")
		var gx := x + s * (long * 3 / 4)                              # a painted gable set back under it
		for dz2 in range(-half + 5, half - 4):
			var g1 := int(float(top.call(0.62, absi(dz2) / 5 * 5 + 5))) - 2
			for y in range(eave + 1, g1 + 1):
				shade(gx, y, z + dz2, &"rug", [0, 2, 1][posmod(absi(dz2) + y, 15) / 5])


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
		mass(x, y0 - 1, z, x, y0, z, IRON, 0)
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
		leaves(Vector3i(j, 99, 36), Vector3(32, 14, 26))
		leaves(Vector3i(j - 13, 109, 32), Vector3(18, 10, 18))
		leaves(Vector3i(j + 13, 109, 32), Vector3(18, 10, 18))
		leaves(Vector3i(j, 115, 38), Vector3(18, 9, 18))
	screen(0, 35 if house else w - 1, 37, 67)
	if house:
		screen(36, 91, 37, 48)
		screen(92, w - 1, 37, 67)
	for y: int in [16, 42]:                                        # the canes that bind them, end to end
		mass(0, y, 40, w - 1, y + 2, 42, &"freshoak", 1)
	for x: int in [16, 48, 80, 112]:
		var i := x / 16
		var lean := (-1.0 if x < cx else 1.0)
		for a: float in [0.25, 0.75]:                                   # its fins toward the field
			fins(x, 36, 1, 16, 24, i, PI * a)
		if x in [16, 112]:                                          # these bear the crowns
			limb(Vector3(x, -6, 36), Vector3(x + lean * 2, 66, 36), 5.8, 5.2, i)
			limb(Vector3(x + lean * 2, 64, 36), Vector3(x + lean * 12, 96, 34), 3.8, 3.0, i)
			limb(Vector3(x + lean * 2, 64, 36), Vector3(x - lean * 6, 94, 40), 3.0, 2.6, i)
		else:                                                       # these the house, in their forks
			limb(Vector3(x, -6, 36), Vector3(x, 44, 36), 5.8, 5.2, i)
			if house:
				for z: int in [13, 46]:
					var to := signi(z - 36)
					for k in 2:                                          # a bough under the floor, and the post on it
						mass(x - 2, 35 + k * 5, mini(36 + to * 4, 36 + to * (13 + k * 5)), x + 2, 44, maxi(36 + to * 4, 36 + to * (13 + k * 5)), &"trunk", i)
					mass(x + int(lean) * 8 - 2, 45, z - 2, x + int(lean) * 8 + 2, 86, z + 2, &"trunk", i)
		for y2: int in [15, 41]:
			mass(x - 9, y2, 36, x + 9, y2 + 3, 45, &"rope", 0)
	for x2 in range(0, w, 16):                                      # the walk behind, and the rope along it
		mass(x2, 48, 10, x2 + 15, 50, 31, &"plank", int(VoxelVolume.hash3(x2, 3, 3) * 97.0))
	mass(0, 62, 10, w - 1, 62, 10, &"rope", 0)
	for x3 in range(0, w, 16):
		if posmod(x3, 32) == 16:
			mass(x3 - 1, 47, 10, x3 + 1, 64, 11, &"trunk", 1)
			for k in 2:                                                  # a bracket under it
				mass(x3 - 1, 34 + k * 7, 23 - k * 8, x3 + 1, 47, 31 - k * 8, &"trunk", 1)
	if not house:
		return
	for x4 in range(37, 91, 18):                                    # the floor, out over the face
		mass(x4, 48, 8, mini(x4 + 17, 91), 50, 54, &"plank", int(VoxelVolume.hash3(x4, 4, 3) * 97.0))
	mass(36, 45, 50, 92, 47, 52, &"doak", 0)
	mass(36, 45, 11, 92, 47, 13, &"doak", 0)
	breast(37, 91, 53, 51, 15)
	for x6: int in [36, 91]:
		mass(x6, 51, 40, x6 + 1, 63, 52, &"reedthatch", 1)
		mass(x6, 64, 40, x6 + 1, 65, 52, &"doak", 0)
	mass(36, 84, 12, 92, 86, 14, &"doak", 0)
	mass(36, 84, 49, 92, 86, 51, &"doak", 0)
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
	for k in 5:
		var a := TAU * float(k) / 5.0 + 0.5
		limb(Vector3(cx + 1, 172 + (k % 3) * 5, cz - 1), Vector3(cx + cos(a) * 33.0, 203, cz + sin(a) * 31.0), 4.6, 2.4, k)
	leaves(Vector3i(cx, 204, cz), Vector3(50, 12, 48))
	leaves(Vector3i(cx - 20, 213, cz + 8), Vector3(26, 9, 26))
	leaves(Vector3i(cx + 18, 216, cz - 6), Vector3(28, 11, 26))
	# a ring of canes about its foot, rammed full of earth
	for zc in range(0, d / 4):
		for xc in range(0, w / 4):
			var v := Vector2(float(xc * 4) + 1.5 - float(cx), float(zc * 4) + 1.5 - float(cz))
			if v.length() > 43.0:
				continue
			if v.length() < 38.5:
				mass(xc * 4, -8, zc * 4, xc * 4 + 3, 48, zc * 4 + 3, &"dirt", 1)
				continue
			var k2 := xc * 3 + zc * 7
			var c: Array = CANES[int(VoxelVolume.hash3(k2, 11, sd % 17) * 6.99)]
			var y1 := 67 - int(VoxelVolume.hash3(k2, 14, sd % 7) * 13.0)
			mass(xc * 4, -8, zc * 4, xc * 4 + 3, y1, zc * 4 + 3, c[0], c[1])
			for y3 in range(4 + int(VoxelVolume.hash3(k2, 12, 5) * 14.0), y1 - 3, 21):
				mass(xc * 4, y3, zc * 4, xc * 4 + 3, y3, zc * 4 + 3, &"reedthatch", 3)
			if v.length() > 40.0:                                         # the hoop that holds them
				var o := v.normalized() * 2.0
				mass(xc * 4 + int(round(o.x)), 42, zc * 4 + int(round(o.y)), xc * 4 + 3 + int(round(o.x)), 44, zc * 4 + 3 + int(round(o.y)), &"freshoak", 1)
	# the floor half way up, on its braces
	for k3 in 6:
		var a3 := TAU * float(k3) / 6.0 + 0.52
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
	mass(cx - 8, y - 1, cz - 47, cx + 8, y, cz - 38, &"plank", 2)
	ladder(cx, cz - 47, 0, y)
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
		leaves(Vector3i(cx + s * 57, 130, cz), Vector3(28, 14, 34))
		leaves(Vector3i(cx + s * 66, 147, cz - 6), Vector3(19, 12, 24))
		leaves(Vector3i(cx + s * 60, 139, cz + 24), Vector3(18, 9, 16))
		fins(x, cz, 6, 19, 36, 2 + s, 0.2)
		limb(Vector3(x, -6, cz), Vector3(x + s * 2, 74, cz), 11.5, 9.0, 1 + s)
		limb(Vector3(x + s * 2, 70, cz), Vector3(x + s * 9, 128, cz), 7.0, 4.0, 1 + s)      # one bough up into its crown
		var zb := cz + s * 5                                          # and one over the way, past the other's
		limb(Vector3(x + s, 68, cz), Vector3(cx + s * 37, 88, zb), 9.0, 8.0, 1 + s)
		limb(Vector3(cx + s * 37, 88, zb), Vector3(cx + s * 16, 102, zb), 8.0, 6.6, 1 + s)
		limb(Vector3(cx + s * 16, 102, zb), Vector3(cx - s * 24, 107, zb), 6.6, 4.0, 1 + s)
		for z: int in [cz - 24, cz + 22]:                              # the house's own posts, out of the same boughs
			limb(Vector3(cx + s * 38, 88, cz), Vector3(cx + s * 30, 112, z), 4.0, 3.2, s)
			mass(cx + s * 30 - 2, 108, z - 2, cx + s * 30 + 2, 150, z + 2, &"trunk", s + 1)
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
	shuts = {"how": "lift", "by": WAY_H, "roll": [75, cz + 7, 7]}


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
		mass(x, 62, 58, x + 2, _spring(x) + 1, 60, IRON, 0)
		mass(x + 1, 60, 59, x + 1, 61, 59, IRON, 0)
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
		mass(lx - 1, 40, 84, lx + 1, 42, 90, IRON, 0)
		mass(lx - 1, 34, 84, lx + 1, 39, 86, IRON, 0)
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
			mass(x, 0, 57, x, top, 60, IRON, 0)
	for y in range(8, 64, 12):
		for x2 in range(cx - 26, cx + 26):
			if y + 2 < _spring(x2):
				mass(x2, y, 60, x2, y + 2, 60, IRON, 1)
				if posmod(x2 - cx + 26, 8) in [3, 4]:
					mass(x2, y, 61, x2, y + 2, 61, &"ochre", 0)
	door = [cx, 1, 61, 46, 58]
	shuts = {"how": "lift", "by": 60}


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
