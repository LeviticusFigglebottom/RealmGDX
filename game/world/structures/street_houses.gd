extends CultureForms
## Houses of a street: what a people builds when its village has become a town and stands wall to wall, two and three floors high.
## Out in the country and at the town's edge the same people live as they always did (CultureForms).
##   clanfolk   wynd_house   narrow, its crow-stepped gable to the street, a timber gallery on corbels under the top floor
##              land_house   broad, two booths under arches, a round stair tower at its corner, dormers in a slate roof

const WALL := 5


## Four walls with floors in them: stone to the first floor, harled above, dressed blocks at the corners, a course at every floor.
func _storeys(x0: int, z0: int, x1: int, z1: int, floors: Array, eave: int, harl: StringName) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var ex := mini(ix - x0, x1 - ix)
			var ez := mini(iz - z0, z1 - iz)
			var in_wall := mini(ex, ez) < WALL
			var along := iz if ex < ez else ix
			for y in range(-6, eave + 1):
				if not in_wall:
					if y < 0:
						put(ix, y, iz, &"found")
					elif y == 0:
						put(ix, y, iz, &"slab")
					elif y in floors:
						put(ix, y, iz, &"plank")
					continue
				var corner := maxi(ex, ez) < (13 if posmod(int(floor(float(y) / 6.0)), 2) == 0 else 9)
				if corner or y in floors or y - 1 in floors:
					stone(ix, y, iz, &"ashlar", along, 6, 9 if corner else 14)
				elif y < int(floors[0]):
					stone(ix, y, iz, &"drystone", along, 5, 9)
				else:
					put(ix, y, iz, harl)


## A slate roof between two gables that climb in steps past it. `over` how far its eaves reach; the ridge runs along x or along z.
func _stepped(x0: int, z0: int, x1: int, z1: int, eave: int, ridge: int, harl: StringName, along_x: bool, over := 4) -> void:
	var lo := z0 if along_x else x0
	var hi := z1 if along_x else x1
	var mid := float(lo + hi) * 0.5
	var half := float(hi - lo) * 0.5 + float(over)
	var pitch := float(ridge - eave) / half
	var a0 := x0 if along_x else z0
	var a1 := x1 if along_x else z1
	for c in range(lo - over, hi + over + 1):
		var top := float(ridge) - absf(float(c) - mid) * pitch
		var step := ceilf((float(ridge) - absf(float(c) - mid) * pitch) / 7.0) * 7.0 + 3.0
		for a in range(a0, a1 + 1):
			var gable := a < a0 + WALL or a > a1 - WALL
			var x := a if along_x else c
			var z := c if along_x else a
			if gable and c >= lo and c <= hi:
				for y in range(eave + 1, int(step) + 1):
					if y > int(step) - 2:
						put(x, y, z, &"ashlar")
					else:
						put(x, y, z, harl)
			elif not gable:
				for y2 in range(int(top) - int(ceilf(pitch)) - 1, int(top) + 1):
					shade(x, y2, z, &"slate", posmod(int(floor(float(y2) / 4.0)) + int(floor(float(a + 3 * posmod(y2 / 4, 2)) / 6.0)), 4))
		if absf(float(c) - mid) <= 2.0:
			for a2 in range(a0 + WALL, a1 - WALL + 1):
				put(a2 if along_x else c, ridge + 1, c if along_x else a2, &"sridge")


## A chimney with pots; where the house's smoke leaves.
func _stack(x: int, z: int, y0: int, y1: int, half_x: int, half_z: int) -> void:
	for y in range(y0, y1 + 1):
		for iz in range(z - half_z, z + half_z + 1):
			for ix in range(x - half_x, x + half_x + 1):
				stone(ix, y, iz, &"drystone", ix + iz, 5, 8)
	box(x - half_x - 1, y1 - 1, z - half_z - 1, x + half_x + 1, y1, z + half_z + 1, &"ashlar")
	drum(x, z, y1 + 1, y1 + 6, 0.0, 2.6, &"brick")
	put(x, y1 + 6, z, &"soot")
	smoke = Vector3i(x, y1 + 7, z)


## A window with a stone round it; every so often its shutters, open, in the house's own colour.
func _light(x: int, y: int, z: int, hh: int, paint: StringName, shutters: bool) -> void:
	window(x, y, z, 8, hh, &"ashlar")
	box(x - 6, y - 2, z + 1, x + 6, y - 1, z + 2, &"ashlar")
	if shutters:
		for s: int in [-1, 1]:
			box(x + s * 9 - 3, y, z + 1, x + s * 9 + 3, y + hh - 1, z + 1, paint)
			box(x + s * 9 - 3, y + 3, z + 2, x + s * 9 + 3, y + 3, z + 2, &"doak")
			box(x + s * 9 - 3, y + hh - 4, z + 2, x + s * 9 + 3, y + hh - 4, z + 2, &"doak")


func _harl() -> StringName:
	return [&"whitewash", &"ochre", &"whitewash", &"rosewash", &"drystone"][int(rnd(11) * 4.99)]


func _paint() -> StringName:
	return [&"dpaint", &"rpaint", &"doak"][int(rnd(12) * 2.99)]


func _wynd_house() -> void:
	var tall := 0 if rnd(13) < 0.35 else 1                       # two floors and a loft, or three
	var floors := [42, 78]
	var eave := 82 + tall * 32
	var ridge := eave + 50
	var x0 := 8
	var x1 := w - 9
	var z0 := 6
	var z1 := d - 25
	var harl := _harl()
	var paint := _paint()
	_storeys(x0, z0, x1, z1, floors, eave, harl)
	_stepped(x0, z0, x1, z1, eave, ridge, harl, false)
	var dx := cx + (-14 if rnd(14) < 0.5 else 14)
	doorway(dx, 1, z1 - WALL + 1, z1, 20, 34, &"ashlar")
	box(dx - 13, -3, z1 + 1, dx + 13, 0, z1 + 9, &"slab")
	var wx := 2 * cx - dx
	_light(wx + (3 if wx > cx else -3), 14, z1, 14, paint, false)
	# the gallery of boards on its corbels
	var gy: int = floors[1] if tall == 1 else floors[0]
	for ix in range(x0 + 3, x1 - 2):
		for iz in range(z1 + 1, z1 + 13):
			put(ix, gy, iz, &"plank")
			var front := iz > z1 + 10 or ix < x0 + 5 or ix > x1 - 5
			for y in range(gy + 1, gy + 30):
				if front and (y < gy + 11 or y > gy + 25):
					shade(ix, y, iz, &"plank", posmod(ix / 5 + iz / 5, 3))
				elif front and (posmod(ix - x0 - 3, 16) < 2 or ix < x0 + 5 and iz == z1 + 12 or ix > x1 - 5 and iz == z1 + 12):
					put(ix, y, iz, &"doak")
			shade(ix, gy + 34 - (iz - z1) / 3, iz, &"slate", posmod(ix / 6, 4))
			shade(ix, gy + 33 - (iz - z1) / 3, iz, &"slate", posmod(ix / 6, 4))
			for y3 in range(gy + 30, gy + 33 - (iz - z1) / 3):
				if front:
					put(ix, y3, iz, &"plank")
	for bx: int in [x0 + 8, cx, x1 - 8]:
		rod(Vector3(bx, gy - 13, z1 + 1), Vector3(bx, gy - 1, z1 + 11), 1.3, &"doak")
	for s: int in [-1, 1]:
		_light(cx + s * 18, gy + 11, z1, 14, paint, false)
	if tall == 1:
		for s2: int in [-1, 1]:
			_light(cx + s2 * 18, int(floors[0]) + 9, z1, 15, paint, rnd(15) < 0.6)
	_light(cx, eave + 8, z1, 11, paint, false)
	for z3: int in [z0 + 24, z1 - 26]:
		window(x0, int(floors[0]) + 11, z3, 6, 11, &"ashlar", 1)
		window(x1, int(floors[0]) + 11, z3, 6, 11, &"ashlar", 1)
	_stack(cx, z0 + 7, eave, ridge + 15, 9, 5)
	furnish(cx, 1, cz - 14, 24, &"rpaint")


func _land_house() -> void:
	var floors := [42, 78]
	var eave := 108
	var ridge := 146
	var x0 := 10
	var x1 := w - 11
	var z0 := 6
	var z1 := d - 29
	var harl := _harl()
	var paint := _paint()
	_storeys(x0, z0, x1, z1, floors, eave, harl)
	_stepped(x0, z0, x1, z1, eave, ridge, harl, true)
	# the stair tower at one corner, under a cap like a hat
	var side := -1 if rnd(14) < 0.5 else 1
	var tx := x0 + 14 if side < 0 else x1 - 14
	var tz := z1 + 2
	drum(tx, tz, -6, eave + 14, 0.0, 17.0, &"drystone", true)
	drum(tx, tz, eave + 12, eave + 14, 0.0, 18.5, &"ashlar", true)
	round_roof(tx, tz, 20.0, 4, &"slate", func(q: float) -> float: return float(eave) + 54.0 - q * 1.95, 4)
	for k in 4:
		window(tx, 20 + k * 25, tz + 17, 3, 9, &"ashlar")
	# two booths under arches, and the door between tower and booth
	var span := (x1 - x0 - 34) / 3
	var from := x0 + 34 if side < 0 else x0
	for b in 3:
		var at := from + span / 2 + b * span
		if b == (0 if side < 0 else 2):
			doorway(at, 1, z1 - WALL + 1, z1, 20, 34, &"ashlar", true)
			box(at - 12, -3, z1 + 1, at + 12, 0, z1 + 8, &"slab")
			continue
		for ix in range(at - 10, at + 11):
			var q2 := float(ix - at) / 11.0
			for y in range(1, 22 + int(sqrt(1.0 - q2 * q2) * 11.0)):
				for z in range(z1 - WALL + 2, z1 + 1):
					gone(ix, y, z)
				put(ix, y, z1 - WALL + 1, &"doak" if posmod(ix, 5) == 0 else &"plank")
			box(ix, 1, z1 - 2, ix, 13, z1 + 3, &"ashlar" if absi(ix - at) > 7 else &"plank")
			for iz in range(z1 + 1, z1 + 14):
				cloth(ix, 38 - (iz - z1) / 2, iz, 0 if posmod(ix - at + 40, 8) < 4 else 2)
	for f: int in floors:
		for b2 in 3:
			_light(from + span / 2 + b2 * span, f + 9, z1, 16, paint, rnd(20 + f / 10) < 0.5)
	# dormers
	for b3 in 2:
		var mx := from + span + b3 * span
		box(mx - 8, eave - 2, z1 - 9, mx + 8, eave + 16, z1, harl)
		for ix4 in range(mx - 10, mx + 11):
			for iz4 in range(z1 - 20, z1 + 3):
				for y4 in 3:
					shade(ix4, eave + 27 - absi(ix4 - mx) - y4, iz4, &"slate", posmod(ix4 / 4 + iz4 / 5, 4))
			for y5 in range(eave + 17, eave + 25 - absi(ix4 - mx)):
				put(ix4, y5, z1, harl)
		window(mx, eave + 3, z1, 8, 11, &"ashlar")
	for zc in [z0 + 24, z1 - 26]:
		for f2: int in floors:
			window(x0 if side > 0 else x1, f2 + 10, zc, 6, 12, &"ashlar", 1)
	_stack(x1 - 7 if side < 0 else x0 + 7, (z0 + z1) / 2, eave, ridge + 17, 5, 10)
	furnish(cx, 1, cz - 14, 26, &"rug")
