class_name CultureHalls
extends CultureForms
## The houses a community is known by (docs/cloud/ct/BUILDINGS.md; docs/cloud/dg/HOUSES.md), each in the form of three peoples:
##   the chief's hall     chief_blackhouse (clanfolk), chief_mead_hall (fjordfolk), water_court (wellfolk)
##   where a village meets village_hall (hearthfolk), polder_hall (fenfolk), council_longhouse (canopy kin)
##   the bank             bank_house (hearthfolk), argentaria (imperial), money_court (wellfolk)
##   the general store    general_store (hearthfolk), clan_store (clanfolk), stilt_store (fenfolk)
##   the stable           stable_yard (hearthfolk), clan_stable (clanfolk), horse_lines (steppe riders)
##   the rich farm        manor_farm (hearthfolk), fjord_farm (fjordfolk), villa_farm (imperial)
## and beside them a shop for each other people, basilica and ziggurat_court, common_oven and wash_house; what a quarter is known by from
## its way in: jetty, spoil_heap, salt_pans, hide_frames, and a gate_ for each of the ten peoples (THING_SIZES).
## Same strokes, same contract as CultureForms, whose LOT_SIZES hold their lots and whose grow() makes them: front to +Z,
## one doorway a walker fits, a floor of three metres clear behind it, nothing afloat. What the house is for stands in it.

const IRON := &"iron"               # theme-lint: ok, the palette's own material id


# ------------------------------------------------------------------ strokes of these houses

## A gabled roof over a rectangle, `t` thick; the ridge along x or along z. Eaves stand out `over`.
func _gable(x0: int, z0: int, x1: int, z1: int, eave: int, ridge: int, over: int, g: StringName, along_x := true, bow := 1.0) -> void:
	var m := float((z0 + z1) if along_x else (x0 + x1)) * 0.5
	var half := float((z1 - z0) if along_x else (x1 - x0)) * 0.5 + float(over)
	for iz in range(maxi(z0 - over, 0), mini(z1 + over, d - 1) + 1):
		for ix in range(maxi(x0 - over, 0), mini(x1 + over, w - 1) + 1):
			var q := absf(float(iz if along_x else ix) - m) / half
			var top := roundi(lerpf(float(ridge), float(eave), pow(minf(q, 1.0), bow)))
			var nxt := roundi(lerpf(float(ridge), float(eave), pow(minf(q + 1.0 / half, 1.0), bow)))
			for y in range(mini(top - 3, nxt - 1), top + 1):
				shade(ix, y, iz, g, (y / 4) % 3 + int(VoxelVolume.hash3(ix, y, iz) * 1.6))
	for k in range((x0 - over) if along_x else (z0 - over), ((x1 + over) if along_x else (z1 + over)) + 1):      # the ridge's own course
		var a := int(m)
		for s in range(-1, 2):
			var px: int = k if along_x else a + s
			var pz: int = a + s if along_x else k
			if px >= 0 and pz >= 0 and px < w and pz < d:
				shade(px, ridge + 1, pz, g, 1)
				shade(px, ridge, pz, g, 1)
				shade(px, ridge - 1, pz, g, 1)


## Height of that roof's underside at (ix, iz).
func _under(x0: int, z0: int, x1: int, z1: int, eave: int, ridge: int, over: int, along_x: bool, ix: int, iz: int, bow := 1.0) -> int:
	var m := float((z0 + z1) if along_x else (x0 + x1)) * 0.5
	var half := float((z1 - z0) if along_x else (x1 - x0)) * 0.5 + float(over)
	return roundi(lerpf(float(ridge), float(eave), pow(minf(absf(float(iz if along_x else ix) - m) / half, 1.0), bow))) - 3


## Four walls with their gables, a floor, a footing. `wall`: frame (plaster between oak), log, or a stone or plain group.
func _walls(x0: int, z0: int, x1: int, z1: int, eave: int, ridge: int, over: int, wall: StringName, floor_g: StringName, along_x := true, thick := 4, bow := 1.0) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			if e >= thick:
				put(ix, 0, iz, floor_g)
				put(ix, -1, iz, &"found")
				continue
			var top := _under(x0, z0, x1, z1, eave, ridge, over, along_x, ix, iz, bow)
			for y in range(-6, top + 1):
				_wall_bit(ix, y, iz, wall, (ix - x0) if (iz - z0 < thick or z1 - iz < thick) else (iz - z0), top)


func _wall_bit(ix: int, y: int, iz: int, wall: StringName, along: int, top: int) -> void:
	match wall:
		&"frame":
			if y < 5:
				stone(ix, y, iz, &"found", along)
			elif posmod(along, 18) < 3 or y in [5, 6, 26, 27] or y >= top - 1:
				put(ix, y, iz, &"oak")
			else:
				put(ix, y, iz, &"plast")
		&"logwall":
			if y < 4:
				put(ix, y, iz, &"drystone")
			else:
				shade(ix, y, iz, wall, 3 if posmod(y, 5) == 0 else (y / 5) % 3)
		&"drystone", &"ashlar", &"brick":
			stone(ix, y, iz, wall, along, 5 if wall != &"brick" else 4, 10)
		_:
			put(ix, y, iz, wall if y >= 0 else &"found")


## A window with iron before it: a money house's.
func _barred(x: int, y: int, z: int, ww: int, hh: int, frame: StringName, axis := 0) -> void:
	window(x, y, z, ww, hh, frame, axis)
	for k in range(-ww / 2 - 1, ww / 2 + 2):
		for iy in range(y - 2, y + hh + 2):
			if posmod(k + ww / 2, 3) != 0 and posmod(iy - y, 7) != 3:
				continue
			if axis == 0:
				put(x + k, iy, z + 1, IRON)
			else:
				put(x + (1 if x > cx else -1), iy, z + k, IRON)


## A sign on an iron arm over the street, both faces alike: `rows` drawn with letters of `key` (space: none), on a board.
func _sign(x: int, y: int, z: int, rows: Array, key: Dictionary, wood: StringName = &"plank") -> void:
	board = [x, y, z]
	var n: int = String(rows[0]).length()
	box(x, y + 2, z, x, y + 3, z + n + 3, IRON)
	for i in n:
		put(x, y + 1, z + 2 + i, &"oak")
	for r in rows.size():
		for i2 in n:
			var c: String = String(rows[r])[i2]
			for dx in range(-1, 2):
				put(x + dx, y - r, z + 2 + i2, key[c] if key.has(c) and dx != 0 else wood)
	for i3 in n:
		put(x, y - rows.size(), z + 2 + i3, &"oak")


func _table(x0: int, z0: int, x1: int, z1: int, y := 1, bench := true) -> void:
	_piece(&"table")
	for x: int in [x0 + 1, x1 - 1]:
		for z: int in [z0 + 1, z1 - 1]:
			post(x, y, z, y + 9, 0, &"oak")
	box(x0, y + 10, z0, x1, y + 11, z1, &"plank")
	_done()
	if bench:
		for z2: int in [z0 - 7, z1 + 4]:
			_bench(x0, z2, x1, z2 + 3, y)


func _bench(x0: int, z0: int, x1: int, z1: int, y := 1) -> void:
	_piece(&"bench")
	box(x0, y + 5, z0, x1, y + 6, z1, &"plank")
	for k: Vector2i in [Vector2i(x0, z0), Vector2i(x1, z0), Vector2i(x0, z1), Vector2i(x1, z1)]:
		post(k.x, y, k.y, y + 4, 0, &"oak")
	_done()


## Shelves against a wall that looks to +z (`s` 1) or -z (-1), goods on them.
func _shelves(x0: int, x1: int, z: int, y: int, s: int, rows := 3) -> void:
	_piece(&"stocked_shelf")
	var goods: Array[StringName] = [&"straw", &"rpaint", &"linen", &"ochre", &"tunic", &"belt", &"ochre"]
	for x: int in [x0, x1]:
		box(x, y, mini(z, z + s * 5), x, y + rows * 10 + 1, maxi(z, z + s * 5), &"oak")
	for r in rows + 1:
		box(x0, y + r * 10 + 1, mini(z, z + s * 5), x1, y + r * 10 + 1, maxi(z, z + s * 5), &"plank")
		if r == rows:
			continue
		var x2 := x0 + 2
		var k := r
		while x2 < x1 - 5:
			var ww := 3 + int(VoxelVolume.hash3(x2, r, sd % 97) * 3.0)
			box(x2, y + r * 10 + 2, mini(z + s, z + s * 4), x2 + ww - 1, y + r * 10 + 4 + int(VoxelVolume.hash3(x2, r, 5) * 4.0), maxi(z + s, z + s * 4), goods[posmod(k + x2, goods.size())])
			x2 += ww + 1
			k += 1
	_done()


func _barrel(x: int, y: int, z: int, r := 4, hh := 11) -> void:
	_piece(&"barrel")
	drum(x, z, y, y + hh, 0.0, float(r) + 0.3, &"plank")
	for yy: int in [y + 2, y + hh - 2]:
		drum(x, z, yy, yy, float(r) - 0.6, float(r) + 0.3, IRON)
	_done()


func _sack(x: int, y: int, z: int, g: StringName = &"linen") -> void:
	_piece(&"sack")
	for iy in 8:
		var r := 3.6 - absf(float(iy) - 3.0) * 0.35
		drum(x, z, y + iy, y + iy, 0.0, r, g)
	put(x, y + 8, z, &"rope")
	_done()


func _fire(x: int, y: int, z: int, hx: int, hz: int) -> void:
	_piece(&"interior_hearth")
	for a in range(-hx, hx + 1):
		for b in range(-hz, hz + 1):
			put(x + a, y, z + b, &"cobble" if absi(a) > hx - 2 or absi(b) > hz - 2 else &"ember")
	rod(Vector3(x - hx + 2, y + 1, z - 1), Vector3(x + hx - 2, y + 2, z + 1), 0.7, &"char")
	_done()


func _bed(x: int, z: int, y: int, cover: StringName) -> void:
	_piece(&"bed")
	box(x, y, z, x + 13, y + 4, z + 25, &"plank")
	box(x + 1, y + 5, z + 1, x + 12, y + 6, z + 24, cover)
	box(x + 1, y + 7, z + 1, x + 12, y + 8, z + 5, &"linen")
	_done()


## A lantern on a chain from what is over it.
func _lantern(x: int, y: int, z: int) -> void:
	var up := y + 4
	while up < h - 1 and not filled(x, up, z):
		put(x, up, z, IRON)
		up += 1
	if up >= h - 1:
		for yy in range(y + 4, up):
			gone(x, yy, z)
		return
	box(x - 1, y + 3, z - 1, x + 1, y + 3, z + 1, IRON)
	box(x - 1, y, z - 1, x + 1, y + 2, z + 1, &"lamp")
	box(x - 1, y - 1, z - 1, x + 1, y - 1, z + 1, IRON)


## A round shield on a wall that looks to +z.
func _shield(x: int, y: int, z: int, k: int) -> void:
	var cols: Array[StringName] = [&"rpaint", &"ochre", &"tunic", &"whitewash"]
	for a in range(-5, 6):
		for b in range(-5, 6):
			var r := a * a + b * b
			if r <= 27:
				put(x + a, y + b, z, IRON if r <= 2 or r > 22 else cols[posmod(k + (1 if a * b > 0 else 0), cols.size())])


## Antlers over a door or a seat, on a wall that looks to +z.
func _antlers(x: int, y: int, z: int) -> void:
	box(x - 2, y - 3, z, x + 2, y + 1, z + 1, &"oak")
	for s: int in [-1, 1]:
		rod(Vector3(x + s * 2, y + 1, z + 1), Vector3(x + s * 9, y + 8, z + 1), 0.5, &"linen")
		rod(Vector3(x + s * 5, y + 4, z + 1), Vector3(x + s * 5, y + 10, z + 1), 0.4, &"linen")
		rod(Vector3(x + s * 8, y + 7, z + 1), Vector3(x + s * 13, y + 9, z + 1), 0.4, &"linen")


## The seat of whoever speaks last here: a step, a high back; it looks to +x, -x (axis 0) or +z (axis 1).
func _high_seat(x: int, z: int, y: int, axis: int, s: int, g: StringName) -> void:
	if axis == 0:
		box(x - 8, y, z - 12, x + 8, y + 1, z + 12, &"plank")
		box(x - 5, y + 2, z - 7, x + 5, y + 8, z + 7, &"oak")
		box(x - s * 5 - 1, y + 9, z - 7, x - s * 5 + 1, y + 26, z + 7, &"oak")
		box(x - 4, y + 9, z - 5, x + 4, y + 9, z + 5, g)
		for e: int in [-7, 7]:
			box(x - 5, y + 9, z + e, x + 5, y + 14, z + e, &"oak")
			put(x - s * 5, y + 27, z + e, &"ochre")
	else:
		box(x - 12, y, z - 8, x + 12, y + 1, z + 8, &"plank")
		box(x - 7, y + 2, z - 5, x + 7, y + 8, z + 5, &"oak")
		box(x - 7, y + 9, z - s * 5 - 1, x + 7, y + 26, z - s * 5 + 1, &"oak")
		box(x - 5, y + 9, z - 4, x + 5, y + 9, z + 4, g)
		for e2: int in [-7, 7]:
			box(x + e2, y + 9, z - 5, x + e2, y + 14, z + 5, &"oak")
			put(x + e2, y + 27, z - s * 5, &"ochre")


## An awning over a shop front: from the wall out along +z, striped, on two posts.
func _awning(x0: int, x1: int, y: int, z0: int, z1: int, a: int, b: int, foot := 0) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			cloth(ix, y - (iz - z0) / 3, iz, a if posmod(ix - x0, 12) < 6 else b)
	for x: int in [x0 + 1, x1 - 1]:
		post(x, foot, z1 - 1, y - (z1 - 1 - z0) / 3 - 1, 1, &"oak")


# ------------------------------------------------------------------ the chief's hall

## Clanfolk: a blackhouse as long as three, two hearths, the beasts' end behind a hurdle, shields under the eave, a loft for the men.
func _chief_blackhouse() -> void:
	var half := 44.0
	var zc := 54
	var L := float(cx) - half - 6.0
	var g: StringName = &"straw" if rnd(8) < 0.5 else &"turf"
	for iz in range(0, d):
		for ix in range(0, w):
			var px := maxf(absf(float(ix - cx)) - L, 0.0)
			var r := Vector2(px, float(iz - zc)).length()
			if r > half:
				continue
			if r > half - 11.0:
				for y in range(-5, 31 - int((half - r) * 0.1)):
					stone(ix, y, iz, &"drystone", ix + iz, 5, 9)
				put(ix, 31, iz, &"turf")
			else:
				put(ix, 0, iz, &"path")
			if r <= half - 4.0:
				var top := 27.0 + 50.0 * pow(1.0 - r / (half - 4.0), 0.66)
				var nxt := 27.0 + 50.0 * pow(maxf(1.0 - (r + 1.0) / (half - 4.0), 0.0), 0.66)
				for y2 in range(mini(int(top) - 5, int(nxt) - 1), int(top) + 1):
					if y2 > 30 or r > half - 11.0:
						shade(ix, y2, iz, g, (y2 / 4) % 3 + int(VoxelVolume.hash3(ix, y2, iz) * 1.6))
				if posmod(ix, 16) == 0 and px == 0.0 and top > 30.0:
					put(ix, int(top) + 1, iz, &"ligger")
	for x in range(cx - int(L), cx + int(L) + 1, 16):              # the ropes' stones
		for z: int in [zc - 32, zc + 33]:
			box(x - 1, 31, z - 1, x + 1, 35, z + 1, &"drystone")
	# the porch: two dressed stones and a lintel, antlers over it, shields to both sides
	var zf := zc + int(half)
	box(cx - 18, -4, zf - 12, cx + 18, 42, zf + 4, &"ashlar")
	box(cx - 20, 43, zf - 13, cx + 20, 46, zf + 5, &"drystone")
	doorway(cx, 1, zf - 13, zf + 4, 20, 34 if rooms < 1 else 37, &"oak")
	_antlers(cx, 39, zf + 5)
	for k in 8:
		var sx: int = cx + (28 + (k / 2) * 14) * (1 if k % 2 == 0 else -1)
		_shield(sx, 19, zf + 1, k)
		put(sx, 19, zf, IRON)
	# beams, the loft at the chief's end with its ladder
	for bx in range(cx - 88, cx + 89, 22):
		if absi(bx - cx) > 10:
			box(bx, 34, zc - 34, bx + 1, 35, zc + 34, &"oak")
	for lx in range(cx - 104, cx - 65):
		for lz0 in range(zc - 32, zc + 33):
			if Vector2(maxf(float(cx - lx) - L, 0.0), float(lz0 - zc)).length() < half - 8.0:
				box(lx, 36, lz0, lx, 37, lz0, &"plank")
	for lz: int in [-3, 3]:
		rod(Vector3(cx - 58, 1, zc - 22 + lz), Vector3(cx - 66, 40, zc - 22 + lz), 0.7, &"oak")
	for r3 in 8:
		var t := float(r3 + 1) / 9.0
		box(int(cx - 58 - 8.0 * t), int(1.0 + 39.0 * t), zc - 25, int(cx - 58 - 8.0 * t), int(1.0 + 39.0 * t), zc - 19, &"oak")
	# two hearths on the middle line, the long benches between, the chief's seat with the plaid on it
	_fire(cx - 40, 1, zc, 9, 6)
	_fire(cx + 34, 1, zc, 9, 6)
	for s: int in [-1, 1]:
		_bench(cx + (14 if s > 0 else -54), zc - 27, cx + (54 if s > 0 else -26), zc - 23)
	_high_seat(cx - 78, zc, 1, 0, 1, &"rpaint")
	_shield(cx - 24, 24, zc - 33, 2)
	_shield(cx + 24, 24, zc - 33, 1)
	_bed(cx - 100, zc - 14, 1, &"tunic")
	# the cattle end: a hurdle with a gate, straw, a manger, and their own low door in the end wall
	for iz3 in range(zc - 32, zc + 33):
		if absi(iz3 - zc) < 10:
			continue
		for y4: int in [5, 6, 12, 13, 18, 19]:
			put(cx + 62, y4, iz3, &"ligger")
		if posmod(iz3, 8) == 0:
			post(cx + 62, 1, iz3, 21, 1, &"oak")
	for ix5 in range(cx + 64, cx + 104):
		for iz5 in range(zc - 30, zc + 31):
			if vol.get_voxel(ix5, Y0, iz5) != 0 and not filled(ix5, 1, iz5):
				shade(ix5, 0, iz5, &"straw", int(VoxelVolume.hash3(ix5, 0, iz5) * 3.9))
	box(cx + 72, 1, zc - 30, cx + 92, 8, zc - 24, &"plank")
	box(cx + 74, 9, zc - 29, cx + 90, 9, zc - 25, &"straw")
	for yq in range(1, 27):
		for zq in range(zc - 9, zc + 10):
			for xq in range(cx + int(L + half) - 16, w):
				if filled(xq, yq, zq):
					gone(xq, yq, zq)
	for zq2: int in [zc - 10, zc + 10]:
		box(cx + int(L + half) - 11, 1, zq2, cx + int(L + half) - 2, 28, zq2, &"oak")
	drum(cx - 40, zc, 73, 79, 0.0, 3.0, &"soot")
	drum(cx + 34, zc, 73, 79, 0.0, 3.0, &"soot")
	uses.append_array([["high seat", [[cx - 64, zc]]], ["hearth", [[cx + 34, zc + 14]]], ["cattle", [[cx + 56, zc]]]])


## Fjordfolk: the mead hall. High log walls between carved posts, dragons at both gables, the long fire, the high seat between its pillars.
func _chief_mead_hall() -> void:
	var x0 := 18
	var x1 := w - 19
	var z0 := 12
	var z1 := 102
	var roofg: StringName = &"turf" if wealth < 2 else &"shingle"
	box(x0 - 3, -6, z0 - 3, x1 + 3, -1, z1 + 3, &"drystone")
	_walls(x0, z0, x1, z1, 30, 100, 10, &"logwall", &"plank", true, 4, 0.86)
	_gable(x0, z0, x1, z1, 30, 100, 10, roofg, true, 0.86)
	for k in 9:                                                    # leaning staves down the long sides
		var px: int = x0 + 6 + k * (x1 - x0 - 12) / 8
		if absi(px - cx) > 20:
			rod(Vector3(px, 0, z1 + 9), Vector3(px, 30, z1 + 1), 1.3, &"oak")
		rod(Vector3(px, 0, z0 - 9), Vector3(px, 30, z0 - 1), 1.3, &"oak")
	for s: int in [-1, 1]:
		var gx: int = x0 - 9 if s < 0 else x1 + 9
		rod(Vector3(gx, 34, z0 - 6), Vector3(gx, 106, cz_of(z0, z1) + 4), 1.4, &"rpaint")
		rod(Vector3(gx, 34, z1 + 6), Vector3(gx, 106, cz_of(z0, z1) - 4), 1.4, &"rpaint")
		_beast(clampi(gx - s * 6, 16, w - 17), 104, cz_of(z0, z1), s)
	# the porch: its own gable, two carved posts painted, shields
	_gable(cx - 18, z1 - 2, cx + 18, z1 + 16, 38, 62, 3, roofg, false)
	clear(cx - 13, 1, z1 + 1, cx + 13, 38, z1 + 18)
	box(cx - 16, -3, z1, cx + 16, 0, z1 + 18, &"plank")
	for x: int in [cx - 15, cx + 15]:
		post(x, 0, z1 + 15, 42, 2, &"rpaint")
		for yb in range(6, 40, 8):
			box(x - 2, yb, z1 + 13, x + 2, yb + 1, z1 + 17, &"ochre")
	doorway(cx, 1, z1 - 6, z1, 22, 36, &"rpaint")
	for k2 in 6:
		_shield(cx + (34 + (k2 / 2) * 17) * (1 if k2 % 2 == 0 else -1), 22, z1 + 1, k2)
	# inside: two rows of pillars, the long fire, tables on both sides, the high seat at the west end
	var zm := cz_of(z0, z1)
	for px2 in range(cx - 42, cx + 43, 72):
		for pz: int in [zm - 25, zm + 25]:
			post(px2 + 6, 1, pz, _under(x0, z0, x1, z1, 30, 100, 10, true, px2, pz, 0.86) + 1, 2, &"oak")
			box(px2 + 4, 24, pz - 2, px2 + 8, 26, pz + 2, &"rpaint")
	_fire(cx - 2, 1, z0 + 25, 26, 4)
	for s2: int in [-1, 1]:
		_table(cx + (24 if s2 > 0 else -56), z0 + 11, cx + (56 if s2 > 0 else -24), z0 + 17, 1, false)
		_bench(cx + (24 if s2 > 0 else -56), z0 + 5, cx + (56 if s2 > 0 else -24), z0 + 8)
	_high_seat(x0 + 16, zm, 1, 0, 1, &"tunic")
	for pz2: int in [zm - 15, zm + 15]:                            # the seat's pillars
		post(x0 + 12, 1, pz2, 46, 2, &"rpaint")
		box(x0 + 9, 47, pz2 - 3, x0 + 15, 52, pz2 + 3, &"ochre")
	for b: int in [0, 16]:
		_bed(x1 - 20 - b, z0 + 6, 1, &"rug")
	_barrel(x1 - 10, 1, z1 - 12)
	_barrel(x1 - 21, 1, z1 - 10)
	_barrel(x1 - 11, 1, z1 - 23)
	for rx: int in [cx - 30, cx + 22]:                              # the smoke's way out
		box(rx - 6, 98, zm - 4, rx + 6, 99, zm + 4, &"oak")
		clear(rx - 4, 92, zm - 2, rx + 4, 104, zm + 2)
		for lx: int in [rx - 6, rx + 6]:                             # and a louvre over it against the rain
			for lz: int in [zm - 4, zm + 4]:
				post(lx, 96, lz, 107, 0, &"oak")
		box(rx - 7, 108, zm - 5, rx + 7, 109, zm + 5, &"shingle")
	_lantern(cx, 46, z1 - 20)
	uses.append_array([["high seat", [[x0 + 32, zm]]], ["hearth", [[cx, z0 + 38]]], ["table", [[cx + 40, z0 + 24]]]])


## A mud house as CultureForms builds it, its beam ends let into the wall where that leans back from them.
func _mud_house(x0: int, z0: int, x1: int, z1: int, y1: int, g: StringName) -> void:
	_mud_box(x0, z0, x1, z1, y1, g)
	for x in range(x0 + 8, x1 - 6, 11):
		for z: int in [z0, z1 - 1]:
			box(x, y1 - 6, z, x + 1, y1 - 5, z + 1, &"wood")


func cz_of(a: int, b: int) -> int:
	return (a + b) / 2


## Wellfolk: the elder's court. Blind walls to the street, one tall gate; inside an arcade round a basin with green about it, and the
## hall of the carpets behind.
func _water_court() -> void:
	var g: StringName = &"sand" if rnd(2) < 0.5 else &"whitewash"
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := d - 12
	_mud_house(x0, z0, x1, z1, 52, g)
	var a0 := cx - 46
	var a1 := cx + 46
	var b0 := 66
	var b1 := z1 - 30
	var up := 5 if rooms >= 1 else 0            # the arches' shoulders were at a tall one's brow
	clear(a0, 1, b0, a1, 66, b1)
	for iz in range(b0 - 4, b1 + 5):
		for ix in range(a0 - 4, a1 + 5):
			var edge := ix < a0 or ix > a1 or iz < b0 or iz > b1
			if edge:
				for y in range(1, 49):
					var k := posmod((ix - cx + 9) if (iz < b0 or iz > b1) else (iz - (b0 + b1) / 2 + 9), 18)
					var q := (float(k) - 9.0) / 7.0
					if absf(q) < 1.0 and y < 26 + up + int(sqrt(1.0 - q * q) * 10.0):
						gone(ix, y, iz)
					else:
						put(ix, y, iz, &"bluewash" if y > 42 and posmod(ix + iz + y, 6) < 3 else g)
			else:
				put(ix, 0, iz, &"whitewash" if posmod(ix, 12) > 1 and posmod(iz, 12) > 1 else &"bluewash")
	# the basin and its four beds, a runnel to the hall
	var bz := (b0 + b1) / 2
	box(cx - 30, 0, bz - 8, cx - 14, 3, bz + 8, &"whitewash")
	box(cx + 14, 0, bz - 8, cx + 30, 3, bz + 8, &"whitewash")
	for s: int in [-1, 1]:
		box(cx + s * 22 - 6, 3, bz - 6, cx + s * 22 + 6, 3, bz + 6, &"tunic")
		for t: int in [-1, 1]:
			box(cx + s * 33 - 8, 0, bz + t * 17 - 5, cx + s * 33 + 8, 3, bz + t * 17 + 5, &"dirt")
			post(cx + s * 33, 4, bz + t * 17, 26, 1, &"trunk")
			vol.fill_blob(Vector3(cx + s * 33, Y0 + 32, bz + t * 17), Vector3(9, 8, 8), PackedInt32Array(pal.groups[&"leaf"]), 0.3, sd + s * 3 + t)
			for f in 5:
				put(cx + s * 33 - 7 + f * 3, 4, bz + t * 17 + 4 * t, &"flower")
	# the hall behind: a dais of carpets under a dome, the elder's cushion, the coffee fire
	clear(cx - 40, 1, z0 + 5, cx + 40, 47, b0 - 5)
	box(cx - 26, 1, z0 + 5, cx + 26, 3, z0 + 18, &"plank")
	for iz2 in range(z0 + 5, z0 + 19):
		for ix2 in range(cx - 26, cx + 27):
			shade(ix2, 4, iz2, &"rug", 2 if posmod(ix2, 13) < 2 or iz2 == z0 + 18 else (0 if posmod(ix2 + iz2, 6) < 3 else 1))
	box(cx - 8, 5, z0 + 6, cx + 8, 8, z0 + 15, &"rpaint")
	box(cx - 9, 5, z0 + 5, cx + 9, 18, z0 + 6, &"ochre")
	for c: int in [-20, 17]:
		box(cx + c, 5, z0 + 7, cx + c + 4, 8, z0 + 14, &"ochre")
	_bed(x1 - 18, z0 + 6, 1, &"rug")
	_fire(cx + 33, 1, 40, 5, 5)
	_barrel(cx + 34, 1, z0 + 12, 4, 9)
	clear(cx - 20, 47, 22, cx + 20, 52, 50)
	drum(cx, 36, 47, 60, 26.0, 30.0, g)
	_dome(cx, 36, 60, 30.0, &"tunic" if wealth >= 2 else &"bluewash", 9.0)
	drum(cx, 36, 97, 103, 0.0, 1.6, &"ochre")
	for sx: int in [-1, 1]:                                        # passages to both sides of the court, 
		var rx: int = cx + sx * 62
		clear(rx - 9, 1, b0 + 6, rx + 9, 46, b1 - 4)
		clear(mini(cx + sx * 46, cx + sx * 56), 1, bz - 8, maxi(cx + sx * 46, cx + sx * 56), 30 + up, bz + 8)
	# the gate: a pointed arch in tiles as tall as the wall, two lamps
	box(cx - 22, 0, z1 - 4, cx + 22, 62, z1 + 3, g)
	for y3 in range(1, 60):
		for ix3 in range(-20, 21):
			if y3 > 40 - absi(ix3) / 3 or absi(ix3) > 13:
				put(cx + ix3, y3, z1 + 3, &"bluewash" if posmod(ix3 + y3, 6) < 3 else &"tunic")
	doorway(cx, 1, z1 - 6, z1 + 3, 22, 38, &"ochre", true)
	clear(cx - 11, 1, b1 + 1, cx + 11, 38, z1 - 5)
	for lx: int in [cx - 25, cx + 25]:
		box(lx - 1, 34, z1 + 1, lx + 1, 35, z1 + 3, IRON)
		box(lx - 1, 30, z1 + 2, lx + 1, 33, z1 + 4, &"lamp")
	steps(cx, z1 + 4, 1, 14, &"ashlar")
	uses.append_array([["high seat", [[cx, z0 + 26]]], ["bed", [[x1 - 30, z0 + 24]]]])


# ------------------------------------------------------------------ where a village meets

## Hearthfolk: one long room in oak and plaster under a bell; benches face the reeve's table, the notices hang by the door.
func _village_hall() -> void:
	var x0 := 12
	var x1 := w - 13
	var z0 := 10
	var z1 := 84
	var roofg: StringName = &"thatch" if wealth < 2 else &"tile"
	_walls(x0, z0, x1, z1, 36, 86, 8, &"frame", &"plank")
	_gable(x0, z0, x1, z1, 36, 86, 8, roofg)
	# the bell
	_walls_turret(cx, cz_of(z0, z1), 80, 104)
	# a porch one can wait under, a bench on each side
	_gable(cx - 20, z1 - 2, cx + 20, z1 + 18, 38, 58, 3, roofg, false)
	clear(cx - 17, 1, z1 + 1, cx + 17, 36, z1 + 21)
	box(cx - 19, -3, z1, cx + 19, 0, z1 + 20, &"ashlar")
	for x: int in [cx - 18, cx + 18]:
		post(x, 1, z1 + 17, 38, 1, &"oak")
		box(x - 1, 1, z1 + 1, x + 1, 8, z1 + 15, &"plank")
	doorway(cx, 1, z1 - 4, z1, 22, 34, &"oak")
	for x2: int in [cx - 58, cx - 38, cx + 38, cx + 58]:
		window(x2, 14, z1, 8, 14, &"oak")
		window(x2, 14, z0, 8, 14, &"oak")
	# the board of notices
	box(cx - 34, 9, z1 + 1, cx - 24, 27, z1 + 1, &"plank")
	for n in 5:
		box(cx - 33 + (n % 3) * 3, 11 + (n / 2) * 5, z1 + 2, cx - 32 + (n % 3) * 3, 14 + (n / 2) * 5, z1 + 2, &"whitewash")
	# inside: the table across the west end, a chair with a back, rows of benches, a hearth in the east
	_high_seat(x0 + 14, cz_of(z0, z1), 1, 0, 1, &"rpaint")
	_table(x0 + 26, z0 + 18, x0 + 33, z1 - 18, 1, false)
	put(x0 + 29, 13, z0 + 30, &"lamp")
	box(x0 + 27, 13, z0 + 40, x0 + 32, 13, z0 + 46, &"whitewash")
	for k in 3:
		_bench(cx - 32 + k * 14, z0 + 8, cx - 29 + k * 14, z0 + (26 if rooms < 1 else 23))
	for k2 in 2:
		_bench(cx - 32 + k2 * 14, z1 - (26 if rooms < 1 else 23), cx - 29 + k2 * 14, z1 - 8)
	box(x1 - 14, 1, cz_of(z0, z1) - 14, x1 - 4, 44, cz_of(z0, z1) + 14, &"brick")
	clear(x1 - 14, 1, cz_of(z0, z1) - 8, x1 - 8, 17, cz_of(z0, z1) + 8)
	_fire(x1 - 11, 1, cz_of(z0, z1), 3, 7)
	box(x1 - 9, 40, cz_of(z0, z1) - 7, x1 - 1, 98, cz_of(z0, z1) + 7, &"brick")
	_shelves(cx + 24, cx + 52, z0 + 4, 1, 1, 2)
	for bx in range(x0 + 30, x1 - 20, 32):
		box(bx, 38, z0 + 3, bx + 2, 40, z1 - 3, &"oak")
	_lantern(cx + 10, 34, cz_of(z0, z1))
	uses.append_array([["table", [[x0 + 40, z0 + 50]]], ["hearth", [[x1 - 22, (z0 + z1) / 2]]], ["benches", [[cx + 6, z0 + 20]]]])


## An open turret on a ridge with a bell in it.
func _walls_turret(x: int, z: int, y0: int, y1: int) -> void:
	for a: int in [-7, 7]:
		for b: int in [-7, 7]:
			post(x + a, y0 - 8, z + b, y1, 1, &"oak")
	box(x - 8, y0 + 4, z - 8, x + 8, y0 + 5, z + 8, &"oak")
	box(x - 8, y1, z - 8, x + 8, y1 + 1, z + 8, &"oak")
	for k in 12:
		box(x - 11 + k, y1 + 2 + k, z - 11 + k, x + 11 - k, y1 + 2 + k, z + 11 - k, &"shingle")
	box(x, y1 - 3, z, x, y1, z, IRON)
	for yb in 9:
		drum(x, z, y1 - 4 - yb, y1 - 4 - yb, 0.0, 2.0 + float(yb) * 0.36, &"ochre")


## Fenfolk: on a mound the water has not reached, tarred boards under reed, a bell by itself, and on the doorpost the floods.
func _polder_hall() -> void:
	var up := 16
	for y in range(-6, up):                                         # the mound, turf over clay
		var k := int(float(maxi(y, 0)) * 0.55)
		for iz in range(2 + k, 108 - k):
			for ix in range(2 + k, w - 2 - k):
				var skin := y == up - 1 or ix < 5 + k or ix > w - 6 - k or iz < 5 + k or iz > 104 - k
				put(ix, y, iz, &"turf" if skin else &"dirt")
	var x0 := 20
	var x1 := w - 21
	var z0 := 18
	var z1 := 92
	box(x0 - 2, up - 1, z0 - 2, x1 + 2, up, z1 + 2, &"brick")
	_tarred(x0, z0, x1, z1, up + 1, up + 36)
	box(x0 + 3, up, z0 + 3, x1 - 3, up, z1 - 3, &"plank")
	_reed(x0, z0, x1, z1, up + 26, 118, 9)
	clear(x0 + 3, up + 1, z0 + 3, x1 - 3, up + 35, z1 - 3)
	doorway(cx, up + 1, z1 - 3, z1, 22, 34, &"whitewash")
	_dormer(cx, z1, up + 40, 16)
	for x: int in [cx - 48, cx - 30, cx + 30, cx + 48]:
		window(x, up + 12, z1, 8, 11, &"whitewash")
		window(x, up + 12, z0, 8, 11, &"whitewash")
	# the flood marks: a white post beside the door, a notch for each water, the worst of them red and over a man's head
	box(cx + 17, up + 1, z1 + 1, cx + 21, up + 34, z1 + 2, &"whitewash")
	for m: Array in [[5, 0], [8, 0], [14, 0], [17, 0], [23, 0], [30, 1]]:
		box(cx + 17, up + int(m[0]), z1 + 2, cx + 21, up + int(m[0]), z1 + 2, &"rpaint" if int(m[1]) == 1 else &"soot")
	# the stair down the mound
	steps(cx, z1 + 6, up + 1, 14, &"brick")
	box(cx - 14, up - 2, z1 + 1, cx + 14, up, z1 + 5, &"brick")
	# the bell in its own frame, for the dike
	var bx := 28
	var bz := z1 + 26
	for a: int in [-8, 8]:
		rod(Vector3(bx + a, -2, bz), Vector3(bx + a / 2, up + 40, bz), 1.3, &"doak")
	box(bx - 6, up + 40, bz - 2, bx + 6, up + 42, bz + 2, &"doak")
	for k2 in 7:
		box(bx - 8 + k2, up + 43 + k2, bz - 6 + mini(k2, 5), bx + 8 - k2, up + 43 + k2, bz + 6 - mini(k2, 5), &"shingle")
	for yb in 9:
		drum(bx, bz, up + 39 - yb, up + 39 - yb, 0.0, 2.0 + float(yb) * 0.4, &"ochre")
	# inside: the dike reeve's long table down the middle of the back, benches round the walls, the map of the waters
	var off := 4 if rooms >= 1 else 0           # its back bench out of the wall, and a way past its end to the map
	_table(cx - 30 - off, z0 + 9 + off, cx + 30 - off, z0 + 15 + off, up + 1)
	for s: int in [-1, 1]:
		box(cx + s * 56 - 3, up + 1, z0 + 6, cx + s * 56 + 3, up + 6, z1 - 8, &"plank")
	box(cx - 20, up + 14, z0 + 3, cx + 20, up + 30, z0 + 3, &"linen")
	for q in range(-18, 19):
		put(cx + q, up + 21 + int(round(4.0 * sin(float(q) * 0.3))), z0 + 4, &"tunic")
		put(cx + q, up + 26 - int(round(3.0 * sin(float(q) * 0.2))), z0 + 4, &"tunic")
	_fire(cx + 36, up + 1, z1 - 22, 5, 5)
	_lantern(cx, up + 32, cz_of(z0, z1) + 4)
	uses.append_array([["table", [[cx, z0 + 32]]], ["flood map", [[cx + 36, z0 + 14]]], ["benches", [[cx - 48, z0 + 40]]]])


## Canopy kin: the longhouse of the council. No walls: whoever passes hears what is said. Forty sit round the fire; horned gables.
func _council_longhouse() -> void:
	var y := 14
	var x0 := 14
	var x1 := w - 15
	var z0 := 14
	var z1 := 100
	for x in range(x0 + 2, x1, 21):
		for z in range(z0 + 2, z1, 20):
			post(x, -8, z, y - 1, 2, &"goak")
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			shade(ix, y, iz, &"plank", posmod(iz / 5, 3))
			put(ix, y - 1, iz, &"goak")
	# the roof: low eaves, the ridge rising to both ends like a boat, horns over them
	var zm := cz_of(z0, z1)
	for ix2 in range(2, w - 2):
		var u := float(ix2 - cx) / float(cx - 2)
		var ridge := 84.0 + 34.0 * u * u
		for iz2 in range(z0 - 8, z1 + 9):
			var q := absf(float(iz2 - zm)) / (float(z1 - z0) * 0.5 + 8.0)
			var top := lerpf(ridge, 44.0, pow(q, 0.72))
			var nxt := lerpf(ridge, 44.0, pow(minf(q + 0.022, 1.0), 0.72))
			for y2 in range(mini(int(top) - 3, int(nxt) - 1), int(top) + 1):
				shade(ix2, y2, iz2, &"reedthatch", (y2 / 5) % 4 + int(VoxelVolume.hash3(ix2, y2, iz2) * 1.5))
	for s: int in [-1, 1]:
		var gx: int = 3 if s < 0 else w - 4
		for t: int in [-1, 1]:
			rod(Vector3(gx, 108, zm + t * 5), Vector3(gx, 128, zm + t * 13), 1.3, &"rpaint")
			rod(Vector3(gx, 128, zm + t * 13), Vector3(gx, 135, zm + t * 12), 1.0, &"linen")
	# carved posts carry it, painted to a man's height
	for px in range(x0 + 4, x1 - 2, (x1 - x0 - 8) / 6):
		for pz: int in [z0 + 5, z1 - 5]:
			if pz > zm and absi(px - cx) < 14:
				continue
			post(px, y + 1, pz, 50, 2, &"oak")
			for yb in range(y + 3, y + 26, 6):
				box(px - 2, yb, pz - 2, px + 2, yb + 1, pz + 2, &"rpaint" if posmod(yb / 6, 2) == 0 else &"ochre")
	for px2: int in [x0 + 12, x1 - 12]:
		post(px2, y + 1, zm, 90, 2, &"oak")
	_rail(x0, z0, x1, z1, y, cx - 13, cx + 13)
	# two low steps of benches round three sides, mats for those who speak, the fire of the council in the middle
	for k in 2:
		var o := k * 9
		box(x0 + 9 + o, y + 1, z0 + 9 + o, x1 - 9 - o, y + 8 - k * 4, z0 + 15 + o, &"plank")
		box(x0 + 9 + o, y + 1, z0 + 9 + o, x0 + 15 + o, y + 8 - k * 4, z1 - 14, &"plank")
		box(x1 - 15 - o, y + 1, z0 + 9 + o, x1 - 9 - o, y + 8 - k * 4, z1 - 14, &"plank")
	_fire(cx, y + 1, zm - 4, 8, 8)
	rug(cx - 34, y + 1, zm, 8, 6)
	rug(cx + 34, y + 1, zm, 8, 6)
	# the drum that calls them
	drum(x1 - 34, z1 - 12, y + 1, y + 13, 0.0, 6.0, &"oak")
	drum(x1 - 34, z1 - 12, y + 14, y + 14, 0.0, 6.0, &"linen")
	for tx: int in [cx - 13, cx + 13]:
		post(tx, y + 1, z1 - 1, 50, 2, &"rpaint")
	door = [cx, y + 1, z1, 22, 32]
	steps(cx, z1 + 1, y + 1, 11, &"goak")
	uses.append_array([["fire", [[cx, zm + 10]]], ["benches", [[cx - 48, zm]]], ["drum", [[x1 - 48, z1 - 12]]]])


# ------------------------------------------------------------------ the bank

const BALLS := ["  o  ", " ooo ", "  o  ", "     ", "o   o", "ooooo", "o   o"]

## The counter with its grille, the strongroom behind it with an iron door left ajar, coffers and bars of silver on their shelf.
## The room's inner bounds; the counter stands off the back by `deep`.
func _money_room(x0: int, z0: int, x1: int, z1: int, y: int, deep: int, wall: StringName) -> void:
	var zw := z0 + deep
	for ix in range(x0, x1 + 1):
		for iy in range(y, y + 40):
			for t in 4:
				stone(ix, iy, zw + t, wall, ix)
	box(x0, y + 40, z0, x1, y + 42, zw + 3, &"plank")                   # its own ceiling
	var dx := x0 + 14
	var hh := 28 if rooms < 1 else 34                                  # 1.75 m was a door to stoop under
	for iy2 in range(y, y + hh):                                       # the hole, and the door on its hinge into the room
		for ix2 in range(dx - 8, dx + 9):
			for t2 in 4:
				gone(ix2, iy2, zw + t2)
		for k in 15:
			put(dx + 10, iy2, zw + 4 + k, IRON if posmod(iy2, 7) == 0 or posmod(k, 7) == 0 else &"dstone")
	box(dx - 10, y + hh, zw + 4, dx + 9, y + hh + 2, zw + 4, IRON)
	put(dx + 9, y + 13, zw + 14, &"ochre")
	# within: coffers, and the shelf
	var x2 := dx + 14
	var n := 0
	while x2 + 11 < x1 - 1:
		box(x2, y, z0 + 2, x2 + 10, y + 6, z0 + 9, &"oak")
		box(x2, y + 7, z0 + 2, x2 + 10, y + 8, z0 + 9, IRON if n % 2 == 0 else &"oak")
		box(x2 + 4, y + 4, z0 + 10, x2 + 6, y + 6, z0 + 10, &"ochre")
		if n % 2 == 1:                                                 # one stands open
			clear(x2 + 1, y + 6, z0 + 3, x2 + 9, y + 8, z0 + 8)
			box(x2 + 1, y + 5, z0 + 3, x2 + 9, y + 6, z0 + 8, &"ochre")
		x2 += 15
		n += 1
	box(x0 + 26, y + 20, z0, x1 - 2, y + 20, z0 + 6, &"plank")
	for b in 8:
		if x0 + 34 + b * 5 < x1 - 4:
			box(x0 + 30 + b * 5, y + 21, z0 + 1, x0 + 32 + b * 5, y + 22, z0 + 5, &"whitewash" if b % 3 != 0 else &"ochre")
	put(x0 + 28, y + 21, z0 + 3, &"lamp")
	# the counter: oak, iron bars over it, a gap to pass a purse through, the scales
	var zc := zw + 14
	var c0 := x0 + 34
	box(c0, y, zc, x1, y + 13, zc + 5, &"oak")
	box(c0 - 1, y + 14, zc - 1, x1, y + 14, zc + 6, &"plank")
	for ix3 in range(c0, x1 + 1, 3):
		if absi(ix3 - (c0 + x1) / 2) > 5:
			box(ix3, y + 15, zc + 2, ix3, y + 29, zc + 2, IRON)
	box(c0, y + 30, zc + 2, x1, y + 31, zc + 3, &"oak")
	box(c0, y + 14, zc + 2, c0 + 1, y + 40, zc + 3, &"oak")
	var sx := x1 - 9
	box(sx, y + 15, zc, sx, y + 22, zc, &"ochre")
	box(sx - 4, y + 22, zc, sx + 4, y + 22, zc, &"ochre")
	for s: int in [-4, 4]:
		box(sx + s, y + 18, zc, sx + s, y + 21, zc, IRON)
		box(sx + s - 1, y + 17, zc - 1, sx + s + 1, y + 17, zc + 1, &"ochre")
	uses.append_array([["counter", [[(c0 + x1) / 2, zc + 14]]], ["strongroom", [[dx, z0 + 8]]]])


## Hearthfolk: a stone ground floor with iron at every window, oak and plaster over it, three gilt balls on the arm.
func _bank_house() -> void:
	var x0 := 10
	var x1 := w - 11
	var z0 := 8
	var z1 := 112
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			if e < 6:
				for y in range(-6, 44):
					stone(ix, y, iz, &"ashlar", ix + iz, 6, 14)
			else:
				put(ix, 0, iz, &"slab")
				put(ix, -1, iz, &"found")
	_walls(x0 - 3, z0 - 3, x1 + 3, z1 + 3, 78, 118, 5, &"frame", &"plank", true, 4)
	for iz1 in range(z0 - 3, z1 + 4):                                  # that floor belongs one storey up
		for ix1 in range(x0 - 3, x1 + 4):
			var e1 := mini(mini(ix1 - x0, x1 - ix1), mini(iz1 - z0, z1 - iz1))
			for y1 in range(-6, 44):
				if e1 < 0:
					gone(ix1, y1, iz1)
				elif e1 < 6:
					stone(ix1, y1, iz1, &"ashlar", ix1 + iz1, 6, 14)
			put(ix1, 44, iz1, &"oak")
			put(ix1, 45, iz1, &"plank" if e1 >= 1 else &"oak")
	_gable(x0 - 3, z0 - 3, x1 + 3, z1 + 3, 78, 118, 5, &"tile" if wealth > 1 else &"shingle")
	doorway(cx, 1, z1 - 6, z1, 20, 36, &"ashlar", true)
	for x: int in [cx - 36, cx + 36]:
		_barred(x, 16, z1, 11, 16, &"ashlar")
		window(x, 56, z1 + 3, 9, 14, &"oak")
	window(cx, 56, z1 + 3, 9, 14, &"oak")
	for z: int in [44, 76]:
		_barred(x0, 18, z, 9, 14, &"ashlar", 1)
		_barred(x1, 18, z, 9, 14, &"ashlar", 1)
	_sign(cx + 19, 38, z1, BALLS, {"o": &"ochre"}, &"dpaint")
	_money_room(x0 + 6, z0 + 6, x1 - 6, z1 - 6, 1, 19, &"ashlar")
	_bench(x0 + 8, z1 - 30, x0 + 12, z1 - 10)
	_lantern(cx, 34, z1 - 24)
	box(x1 - 26, 90, z0 + 14, x1 - 14, 122, z0 + 26, &"brick")
	steps(cx, z1 + 1, 1, 12, &"ashlar")


## Imperial: the argentaria. Brick faced white, four columns, a frieze; the grilles are bronze, the vault is under its own arch.
func _argentaria() -> void:
	var x0 := 10
	var x1 := w - 11
	var z0 := 8
	var z1 := 106
	box(x0 - 4, -6, z0 - 4, x1 + 4, 3, z1 + 22, &"ashlar")
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			if e < 5:
				for y in range(4, 56):
					put(ix, y, iz, &"rpaint" if y < 16 else (&"ochre" if y in [16, 50] else &"whitewash"))
			else:
				put(ix, 3, iz, &"whitewash" if posmod(ix / 6 + iz / 6, 2) == 0 else &"slab")
	_tiles(x0 - 5, z0 - 5, x1 + 5, z1 + 24, func(ix: int, iz: int) -> float:
		return 56.0 + minf(float(mini(ix - x0 + 5, x1 + 5 - ix)), 90.0) * 0.36)
	for iz2: int in [z1 + 20, z1 + 21]:                               # the pediment
		for ix2 in range(x0 - 3, x1 + 4):
			for y2 in range(50, 54 + int(float(mini(ix2 - x0 + 5, x1 + 5 - ix2)) * 0.36)):
				put(ix2, y2, iz2, &"whitewash" if y2 < 53 or posmod(ix2, 3) != 0 else &"ochre")
	for iz3 in range(z0, z1 + 1):
		for x3: int in [x0, x1]:
			box(x3, 56, iz3, x3, 58, iz3, &"whitewash")
	for c in 4:
		var px: int = [x0 + 6, cx - 22, cx + 22, x1 - 6][c]
		_column(px, z1 + 16, 4, 49, 4)
	box(x0 - 3, 46, z1 + 12, x1 + 3, 50, z1 + 21, &"whitewash")
	board = [cx, 61, z1 + 22]
	for b: int in [-1, 0, 1]:                                         # three balls in the pediment
		drum(cx + b * 11, z1 + 22, 57 - absi(b) * 1, 61 - absi(b) * 1, 0.0, 2.4, &"ochre")
	doorway(cx, 4, z1 - 5, z1, 20, 38, &"ashlar")
	for x: int in [cx - 36, cx + 36]:
		_barred(x, 20, z1, 11, 16, &"ashlar")
	for z: int in [44, 72]:
		_barred(x0, 24, z, 9, 14, &"ashlar", 1)
		_barred(x1, 24, z, 9, 14, &"ashlar", 1)
	_money_room(x0 + 5, z0 + 5, x1 - 5, z1 - 5, 4, 19, &"brick")
	box(x0 + 8, 4, z1 - 34, x0 + 14, 9, z1 - 12, &"whitewash")
	steps(cx, z1 + 23, 4, 30, &"ashlar")
	drum(x1 - 16, z1 - 14, 4, 16, 0.0, 4.0, &"ochre")


## Wellfolk: the money court: thick mud walls, keyholes with iron in them, the strongroom under its own small dome.
func _money_court() -> void:
	var g := _mud_wall()
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := d - 24
	_mud_house(x0, z0, x1, z1, 54, g)
	clear(x0 + 4, 1, z0 + 4, x1 - 4, 49, z1 - 4)
	_money_room(x0 + 4, z0 + 4, x1 - 4, z1 - 4, 1, 21, g)
	drum(x0 + 24, z0 + 22, 50, 56, 13.0, 17.0, g)
	_dome(x0 + 24, z0 + 22, 54, 17.0, &"tunic" if wealth > 1 else &"bluewash", 5.0)
	doorway(cx, 1, z1 - 4, z1, 20, 36, &"tunic", true)
	for ix in range(cx - 16, cx + 17):
		for y in range(1, 46):
			if filled(ix, y, z1) and (absi(ix - cx) > 12 or y > 39):
				put(ix, y, z1, &"bluewash" if posmod(ix + y, 4) < 2 else &"tunic")
	for x: int in [cx - 36, cx + 36]:
		_keyhole(x, 18, z1, 10, 18)
		for k: int in [-4, -1, 2, 5]:
			box(x + k, 17, z1 + 1, x + k, 36, z1 + 1, IRON)
		box(x - 5, 26, z1 + 1, x + 5, 26, z1 + 1, IRON)
		box(x - 5, 16, z1 + 1, x + 5, 16, z1 + 1, IRON)
	_sign(cx + 20, 44, z1, BALLS, {"o": &"ochre"}, &"tunic")
	for iz in range(z1 + 1, z1 + 18):                                   # shade over the money changer's bench
		for ix2 in range(x0 + 4, cx - 14):
			cloth(ix2, 48 - (iz - z1) / 3, iz, 1 if posmod(ix2, 12) < 6 else 0)
	for px: int in [x0 + 5, cx - 15]:
		post(px, 0, z1 + 16, 42, 1, &"wood")
	box(x0 + 12, 0, z1 + 8, cx - 22, 7, z1 + 13, &"plank")
	for c in 4:
		box(x0 + 14 + c * 6, 8, z1 + 9, x0 + 16 + c * 6, 8 + c % 3, z1 + 11, &"ochre" if c % 2 == 0 else &"whitewash")
	rug(x0 + 22, 1, z1 - 20, 9, 9)
	_lantern(cx + 4, 34, z1 - 26)
	box(x0 + 7, 1, z1 - 34, x0 + 12, 6, z1 - 30, &"rpaint")


# ------------------------------------------------------------------ the general store

const SCALES := ["   o   ", "ooooooo", "o  o  o", "ooo ooo", "   o   ", "  ooo  "]


## Hearthfolk: the shop with its street side open: a wide window of small panes, a counter under a striped awning, all of it inside.
func _general_store() -> void:
	var x0 := 10
	var x1 := w - 11
	var z0 := 8
	var z1 := 88
	_walls(x0, z0, x1, z1, 40, 92, 8, &"frame", &"plank")
	_gable(x0, z0, x1, z1, 40, 92, 8, &"thatch" if wealth < 2 else &"tile")
	doorway(cx, 1, z1 - 4, z1, 20, 32, &"dpaint")
	# the shop window, and beside it the open hatch with its board
	var a := cx + 34
	box(a - 18, 8, z1 - 3, a + 18, 10, z1 + 3, &"oak")
	for ix in range(a - 18, a + 19):
		for iy in range(11, 30):
			for t in 4:
				gone(ix, iy, z1 - t)
			put(ix, iy, z1, &"oak" if posmod(ix - a, 6) == 0 or posmod(iy, 6) == 5 or absi(ix - a) == 18 else &"pane")
	for k in 6:                                                    # what is shown behind it
		box(a - 15 + k * 5, 11, z1 - 2, a - 13 + k * 5, 13 + k % 3, z1 - 1, [&"rpaint", &"ochre", &"linen", &"pot", &"tunic", &"straw"][k])
	var b := cx - 34
	for ix2 in range(b - 14, b + 15):
		for iy2 in range(12, 31):
			for t2 in 4:
				gone(ix2, iy2, z1 - t2)
	box(b - 16, 10, z1 - 4, b + 16, 11, z1 + 6, &"plank")
	for x: int in [b - 14, b + 14]:
		post(x, 0, z1 + 5, 9, 0, &"oak")
	for g2 in 4:
		_sack_low(b - 10 + g2 * 7, 12, z1 + 2, [&"linen", &"straw", &"ochre", &"rpaint"][g2])
	_awning(x0 + 4, x1 - 4, 38, z1 + 1, z1 + 19, 0, 2)
	clear(cx - 10, 1, z1 + 1, cx + 10, 30, z1 + 19)
	_sign(x1 - 2, 40, z1 + 1, SCALES, {"o": &"ochre"}, &"rpaint")
	_barrel(cx - 18, 0, z1 + 12, 4, 10)
	_barrel(x1 - 6, 0, z1 + 9, 4, 10)
	# inside: the long counter across the back, shelves to the beams behind it, barrels and sacks down one side, a stove and a stool
	_shelves(x0 + 8, x1 - 8, z0 + 4, 1, 1, 3)
	_counter(cx - 34, z0 + 20, cx + 40, z0 + 25, 1)
	_barrel(x0 + 10, 1, z0 + 34)
	_barrel(x0 + 10, 1, z0 + 45)
	_sack(x0 + 9, 1, z0 + 56)
	_sack(x0 + 9, 1, z0 + 65, &"straw")
	for hx in 5:                                                    # hung from the beam: pans, rope, a ham
		var px := cx - 28 + hx * 14
		box(px, 32, z0 + 22, px, 41, z0 + 22, &"rope")
		box(px - 1, 26, z0 + 21, px + 1, 32, z0 + 23, [IRON, &"rope", &"pot", IRON, &"belt"][hx])
	box(x0 + 4, 41, z0 + 21, x1 - 4, 43, z0 + 23, &"oak")
	_fire(x1 - 13, 1, z1 - 16, 4, 4)
	_lantern(cx, 34, z0 + 44)
	uses.append_array([["counter", [[cx, z0 + 34]]], ["hatch", [[b, z1 - 12]]], ["hearth", [[x1 - 22, z1 - 16]]]])


func _sack_low(x: int, y: int, z: int, g: StringName) -> void:
	_piece(&"small_sack")
	for iy in 4:
		drum(x, z, y + iy, y + iy, 0.0, 3.0 - float(iy) * 0.5, g)
	_done()


## A shop's counter along x: boards on a panelled front, scales and a jar on it.
func _counter(x0: int, z0: int, x1: int, z1: int, y: int) -> void:
	_piece(&"counter")
	for ix in range(x0, x1 + 1):
		for iy in range(y, y + 13):
			for iz in range(z0, z1 + 1):
				put(ix, iy, iz, &"oak" if posmod(ix - x0, 12) < 2 or iy > y + 10 or iy < y + 2 else &"plank")
	box(x0 - 1, y + 13, z0 - 1, x1 + 1, y + 13, z1 + 1, &"plank")
	var sx := x1 - 12
	var zm := (z0 + z1) / 2
	box(sx, y + 14, zm, sx, y + 22, zm, IRON)
	box(sx - 5, y + 22, zm, sx + 5, y + 22, zm, IRON)
	for s: int in [-5, 5]:
		box(sx + s, y + 17, zm, sx + s, y + 21, zm, IRON)
		box(sx + s - 2, y + 16, zm - 1, sx + s + 2, y + 16, zm + 1, &"ochre")
	drum(x0 + 8, zm, y + 14, y + 20, 0.0, 2.4, &"pot")
	box(x0 + 18, y + 14, zm - 1, x0 + 26, y + 15, zm + 1, &"linen")
	_done()


## Clanfolk: a blackhouse that sells: dry stone and roped thatch, a hatch of driftwood boards in the front, creels and peat by the wall.
func _clan_store() -> void:
	var up := 5 if rooms >= 1 else 0            # one stooped under its eaves
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := 94
	var g: StringName = &"straw" if rnd(8) < 0.5 else &"turf"
	_walls(x0, z0, x1, z1, 30 + up, 66 + up, 0, &"drystone", &"path", true, 9, 0.8)
	_gable(x0 + 4, z0 + 4, x1 - 4, z1 - 4, 31 + up, 68 + up, 0, g, true, 0.8)
	for x in range(x0 + 12, x1 - 8, 16):                            # ropes over the ridge, a stone at each end
		for iz in range(z0 + 4, z1 - 3):
			var q := absf(float(iz - cz_of(z0, z1))) / (float(z1 - z0 - 8) * 0.5)
			put(x, roundi(lerpf(68.0, 31.0, pow(q, 0.8))) + 1 + up, iz, &"ligger")
		for z: int in [z0 + 1, z1 - 2]:
			box(x - 1, 28 + up, z - 1, x + 1, 33 + up, z + 1, &"drystone")
	doorway(cx, 1, z1 - 9, z1, 20, 32 + up, &"oak")
	for ix0 in range(cx - 12, cx + 13):                               # the thatch cut back over the door
		for iy0 in range(1, 33 + up):
			for iz0 in range(z1 - 12, z1 + 1):
				if absi(ix0 - cx) <= 10:
					gone(ix0, iy0, iz0)
	box(cx - 14, 33 + up, z1 - 10, cx + 14, 36 + up, z1 + 1, &"ashlar")
	for h2: int in [cx - 42, cx + 42]:                               # two hatches, their shutters down for a board
		for ix in range(h2 - 12, h2 + 13):
			for iy in range(12, 27):
				for iz2 in range(z1 - 9, z1 + 1):
					gone(ix, iy, iz2)
		box(h2 - 14, 10, z1 - 9, h2 + 14, 11, z1 + 9, &"plank")
		for px: int in [h2 - 13, h2 + 13]:
			post(px, 0, z1 + 8, 9, 0, &"oak")
		box(h2 - 14, 27, z1 - 9, h2 + 14, 29, z1 + 1, &"oak")
	for k in 4:
		_sack_low(cx - 51 + k * 6, 12, z1 + 4, [&"linen", &"turf", &"ochre", &"straw"][k])
		box(cx + 32 + k * 6, 12, z1 + 2, cx + 35 + k * 6, 13 + k % 2 * 2, z1 + 6, [&"rug", &"rpaint", &"tunic", &"linen"][k])
	_sign(cx + 17, 40, z1 + 1, SCALES, {"o": &"ochre"}, &"dpaint")
	box(cx + 17, 30, z1, cx + 17, 43, z1 + 1, &"oak")
	for c in 3:                                                      # creels by the wall, and the peat stack
		drum(x0 + 5 + c * 0, z1 + 5, 0 + c * 6, 5 + c * 6, 0.0, 4.4 - float(c) * 0.5, &"ligger")
	box(x1 - 10, 0, z1 + 1, x1, 9, z1 + 7, &"dirt")
	# inside
	_shelves(x0 + 14, x1 - 14, z0 + 9, 1, 1, 2)
	_counter(cx - 40, z0 + 22, cx + 30, z0 + 26, 1)
	_fire(cx + 40, 1, z1 - 24, 5, 5)
	_barrel(x0 + 15, 1, z1 - 34)
	_barrel(x0 + 15, 1, z1 - 22)
	_sack(x0 + 15, 1, z0 + 28)
	drum(cx + 40, z1 - 24, 48, 62 + up, 0.0, 2.6, &"soot")
	uses.append_array([["counter", [[cx, z0 + 36]]], ["hearth", [[cx + 28, z1 - 24]]]])


## Fenfolk: the shop on piles: a deck to lay a punt against, the counter open to it under reed, eels and rope on the rail.
func _stilt_store() -> void:
	var y := 16
	_stilts(6, 6, w - 7, 112, y)
	_tarred(16, 14, w - 17, 90, y + 1, y + 34)
	_reed(16, 14, w - 17, 90, y + 24, 108, 9)
	clear(19, y + 1, 17, w - 20, y + 33, 87)
	doorway(cx, y + 1, 86, 90, 20, 31, &"whitewash")
	_dormer(cx, 90, y + 37, 15)
	var b := cx + 36                                                   # the hatch on the deck
	for ix in range(b - 14, b + 15):
		for iy in range(y + 11, y + 26):
			for t in 4:
				gone(ix, iy, 90 - t)
	box(b - 16, y + 9, 86, b + 16, y + 10, 98, &"plank")
	for px: int in [b - 15, b + 15]:
		post(px, y + 1, 97, y + 8, 0, &"goak")
	for k in 4:
		_sack_low(b - 10 + k * 7, y + 11, 94, [&"linen", &"straw", &"rpaint", &"ochre"][k])
	window(cx - 34, y + 11, 90, 10, 11, &"whitewash")
	_rail(6, 6, w - 7, 112, y, cx - 14, cx + 14)
	steps(cx, 113, y + 1, 10, &"goak")
	for e in range(12, 44, 4):                                         # eels on their pole
		rod(Vector3(e, y + 13, 110), Vector3(e, y + 23, 110), 0.6, &"flint")
	box(10, y + 24, 110, 46, y + 24, 110, &"goak")
	for px2: int in [10, 46]:
		post(px2, y + 1, 110, y + 24, 0, &"goak")
	_barrel(w - 16, y + 1, 105)
	drum(w - 28, 106, y + 1, y + 3, 1.6, 4.4, &"rope")
	drum(w - 28, 106, y + 4, y + 5, 1.8, 4.0, &"rope")
	post(cx - 14, y + 1, 98, y + 40, 1, &"goak")                        # the sign stands on the deck, clear of the reeds
	_sign(cx - 14, y + 38, 99, SCALES, {"o": &"ochre"}, &"whitewash")
	# inside
	_shelves(24, w - 25, 17, y + 1, 1, 3)
	_counter(cx - 30, 32, cx + 34, 36, y + 1)
	_fire(27, y + 1, 66, 4, 4)
	_barrel(w - 26, y + 1, 44)
	_barrel(w - 26, y + 1, 55)
	_sack(w - 26, y + 1, 66)
	_lantern(cx, y + 30, 56)
	uses.append_array([["counter", [[cx, 46]]], ["hearth", [[40, 74]]]])


# ------------------------------------------------------------------ the stable

const HORSESHOE := [" ooo ", "oo oo", "o   o", "o   o", "oo oo"]


## A row of boxes along x from x0, each `ww` wide, their fronts at `z` facing +z, `deep` back to the wall at z - deep. The last holds tack.
func _boxes(x0: int, n: int, ww: int, z: int, deep: int, y := 1) -> void:
	for k in n + 1:
		var x := x0 + k * ww
		box(x, y, z - deep, x + 1, y + 17, z, &"plank")
		post(x, y, z, y + 26, 1, &"oak")
	for k2 in n:
		var xa := x0 + k2 * ww + 2
		var xb := x0 + (k2 + 1) * ww - 1
		for ix in range(xa, xb + 1):
			for iz in range(z - deep, z):
				shade(ix, y - 1, iz, &"straw", int(VoxelVolume.hash3(ix, 1, iz) * 3.9))
		var half := (xb - xa) / 2
		box(xa, y, z, xa + half - 3, y + 12, z, &"plank")                # half a door, the other half stands open for a hand to lead by
		box(xa, y + 13, z, xa + half - 3, y + 13, z, &"oak")
		box(xa + 1, y, z - deep, xb - 1, y + 7, z - deep + 5, &"oak")      # the manger
		box(xa + 2, y + 8, z - deep + 1, xb - 2, y + 8, z - deep + 4, &"hay")
		if k2 == n - 1:
			for t in 3:
				box(xa, y + 13, z - deep + 2 + t * 6, xa, y + 15, z - deep + 5 + t * 6, &"belt")


func _hayrick(x: int, z: int, r: int, hh: int, y := 1) -> void:
	for iy in hh:
		drum(x, z, y + iy, y + iy, 0.0, float(r) * (1.0 - pow(float(iy) / float(hh), 2.2) * 0.8), &"hay")


func _trough(x0: int, z0: int, x1: int, z1: int, y := 1, g: StringName = &"ashlar") -> void:
	box(x0, y, z0, x1, y + 8, z1, g)
	box(x0 + 2, y + 8, z0 + 2, x1 - 2, y + 8, z1 - 2, &"tunic")


func _rail_posts(x0: int, z0: int, x1: int, z1: int, y := 1, hh := 16) -> void:
	var n := maxi(1, maxi(absi(x1 - x0), absi(z1 - z0)) / 24)
	for k in n + 1:
		var t := float(k) / float(n)
		post(roundi(lerpf(x0, x1, t)), y - 3, roundi(lerpf(z0, z1, t)), y + hh, 1, &"oak")
	for yy: int in [y + 7, y + hh - 1]:
		rod(Vector3(x0, yy, z0), Vector3(x1, yy, z1), 0.7, &"oak")


## A cart with its shafts down: along +x.
func _cart(x: int, z: int, y := 1) -> void:
	for s: int in [-9, 9]:
		for a in range(-7, 8):
			for b in range(-7, 8):
				var r := a * a + b * b
				if r <= 52 and (r > 30 or r < 5 or a == 0 or b == 0):
					put(x + a, y + 7 + b, z + s, &"oak")
	box(x - 1, y + 7, z - 9, x + 1, y + 8, z + 9, &"oak")
	box(x - 14, y + 9, z - 7, x + 14, y + 10, z + 7, &"plank")
	for s2: int in [-7, 7]:
		box(x - 14, y + 11, z + s2, x + 14, y + 16, z + s2, &"plank")
		rod(Vector3(x + 14, y + 10, z + s2 * 0.7), Vector3(x + 32, y + 1, z + s2 * 0.7), 0.8, &"oak")
	box(x - 14, y + 11, z - 7, x - 14, y + 16, z + 7, &"plank")


## A yard on the ground: packed earth with stones at its gate.
func _yard(x0: int, z0: int, x1: int, z1: int, g: StringName = &"path") -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			if not filled(ix, 0, iz):
				put(ix, 0, iz, &"straw" if VoxelVolume.hash3(ix / 3, 4, iz / 3) > 0.93 else g)
			if not filled(ix, -1, iz):
				put(ix, -1, iz, &"dirt")


## A wall about a yard, `t` thick, with a gate of `gw` in the middle of its front.
func _yard_wall(x0: int, z0: int, x1: int, z1: int, hh: int, wall: StringName, gw: int, t := 4, cap: StringName = &"") -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var side := ix - x0 < t or x1 - ix < t
			var front := z1 - iz < t
			if not (side or front) or (front and absi(ix - cx) <= gw / 2):
				continue
			for y in range(-6, hh + 1):
				if not filled(ix, y, iz):
					stone(ix, y, iz, wall, ix if front else iz, 5, 11)
			if cap != &"" and not filled(ix, hh + 1, iz):
				put(ix, hh + 1, iz, cap)


## Hearthfolk: a yard with boxes across the back under a hayloft, the ostler's room, a rail and a trough, a gate a cart goes through.
func _stable_yard() -> void:
	var x0 := 10
	var x1 := w - 11
	var z0 := 8
	var z1 := 98
	var g: StringName = &"thatch" if wealth < 2 else &"shingle"
	_walls(x0, z0, x1, z1, 40, 92, 7, &"frame", &"cobble")
	_gable(x0, z0, x1, z1, 40, 92, 7, g)
	doorway(cx, 1, z1 - 4, z1, 34, 34, &"dpaint")
	# the hay door over it, with its beam and a rope
	box(cx - 9, 44, z1 - 10, cx + 9, 64, z1 + 2, &"plank")
	clear(cx - 6, 46, z1 - 1, cx + 6, 60, z1 + 2)
	box(cx - 6, 46, z1 - 2, cx + 6, 60, z1 - 2, &"hay")
	_gable(cx - 10, z1 - 24, cx + 10, z1 + 4, 62, 72, 2, g, false)
	box(cx, 65, z1 - 6, cx, 66, z1 + 12, &"oak")
	box(cx, 46, z1 + 11, cx, 64, z1 + 11, &"rope")
	# boxes: four at the back, two at each end; the aisle between them is five metres wide
	_boxes(x0 + 6, 5, 36, z0 + 32, 27)
	box(x0 + 4, 32, z0 + 4, x1 - 4, 33, z0 + 34, &"plank")                 # the loft over the boxes, hay on it
	for k in 5:
		_hayrick(x0 + 24 + k * 36, z0 + 18, 10, 12, 34)
	for lz: int in [z0 + 38, z0 + 44]:
		rod(Vector3(x1 - 12, 1, lz), Vector3(x1 - 12, 40, lz - 6), 0.7, &"oak")
	for r in 8:
		box(x1 - 12, 4 + r * 4, z0 + 38 - r, x1 - 12, 4 + r * 4, z0 + 44 - r, &"oak")
	_bed(x0 + 6, z1 - 32, 1, &"rug")                                        # the ostler sleeps by them
	_barrel(x1 - 10, 1, z1 - 12)
	for x: int in [cx - 64, cx - 40, cx + 40, cx + 64]:
		window(x, 16, z1, 8, 11, &"oak")
	_lantern(cx, 34, z0 + 52)
	# the yard
	_yard(x0, z1 + 1, x1, d - 8)
	_yard_wall(x0, z1 + 1, x1, d - 8, 18, &"found", 46, 4, &"oak")
	for gx: int in [cx - 27, cx + 27]:
		post(gx, -4, d - 10, 50, 2, &"oak")
	box(cx - 30, 50, d - 12, cx + 30, 53, d - 8, &"oak")
	_hung_sign(cx, 49, d - 10, HORSESHOE, {"o": IRON}, &"ochre")
	_rail_posts(x0 + 14, z1 + 34, x0 + 62, z1 + 34)
	_trough(x0 + 12, z1 + 50, x0 + 44, z1 + 60)
	_cart(x1 - 34, z1 + 48)
	_hayrick(x1 - 18, z1 + 16, 12, 22)
	uses.append_array([["boxes", [[x0 + 24, z0 + 44], [x1 - 30, z0 + 44]]], ["ladder", [[x1 - 22, z0 + 44]]], ["bed", [[x0 + 30, z1 - 20]]]])


## A sign hung from a beam across a gate: read by whoever comes along z, both faces alike.
func _hung_sign(x: int, y: int, z: int, rows: Array, key: Dictionary, wood: StringName) -> void:
	board = [x, y - 3, z]
	var n: int = String(rows[0]).length()
	for s: int in [-n / 2, n / 2]:
		box(x + s, y - 2, z, x + s, y, z, IRON)
	for iy in range(-1, rows.size() + 1):
		for ix in range(-n / 2 - 1, n / 2 + 2):
			for dz in range(-1, 2):
				var c := " "
				if iy >= 0 and iy < rows.size() and ix + n / 2 >= 0 and ix + n / 2 < n:
					c = String(rows[iy])[ix + n / 2]
				put(x + ix, y - 3 - iy, z + dz, key[c] if key.has(c) and dz != 0 else wood)


## Clanfolk: a long low byre of dry stone for the garrons, turf over it, a fold of field stones before it.
func _clan_stable() -> void:
	var up := 5 if rooms >= 1 else 0            # one stooped under its eaves
	var x0 := 10
	var x1 := w - 11
	var z0 := 8
	var z1 := 104
	_walls(x0, z0, x1, z1, 30 + up, 66 + up, 0, &"drystone", &"cobble", true, 9, 0.8)
	_gable(x0 + 4, z0 + 4, x1 - 4, z1 - 4, 31 + up, 68 + up, 0, &"turf", true, 0.8)
	doorway(cx, 1, z1 - 9, z1, 30, 32 + up, &"oak")
	for ix0 in range(cx - 15, cx + 16):
		for iy0 in range(1, 33 + up):
			for iz0 in range(z1 - 14, z1 + 1):
				gone(ix0, iy0, iz0)
	box(cx - 19, 33 + up, z1 - 10, cx + 19, 36 + up, z1 + 1, &"ashlar")
	_boxes(x0 + 12, 5, 33, z0 + 32, 23)
	_bed(x0 + 12, z1 - 38, 1, &"rug")
	_hayrick(x1 - 24, z1 - 24, 9, 20)
	_yard(x0, z1 + 1, x1, d - 8, &"dirt")
	for iz in range(z1 + 1, d - 7):                                         # the fold: field stones, higher and lower
		for ix in range(x0, x1 + 1):
			var side := ix - x0 < 7 or x1 - ix < 7
			var front := d - 8 - iz < 7
			if (side or front) and not (front and absi(ix - cx) <= 22):
				var top := 14 + int(3.0 * sin(float(ix + iz) * 0.11) + 2.0 * VoxelVolume.hash3(ix / 5, 2, iz / 5))
				for y in range(-5, top):
					stone(ix, y, iz, &"drystone", ix + iz, 4, 8)
	for gx: int in [cx - 25, cx + 25]:
		post(gx, -4, d - 11, 48, 2, &"oak")
	rod(Vector3(cx - 25, 47, d - 11), Vector3(cx + 25, 47, d - 11), 1.6, &"oak")
	_hung_sign(cx, 45, d - 11, HORSESHOE, {"o": IRON}, &"turf")
	_antlers(cx, 52, d - 11)
	_rail_posts(x0 + 18, z1 + 30, x0 + 66, z1 + 30)
	_trough(x1 - 50, z1 + 24, x1 - 20, z1 + 34, 1, &"drystone")
	box(x1 - 22, 1, z1 + 46, x1 - 10, 12, z1 + 66, &"dirt")
	uses.append_array([["boxes", [[x0 + 28, z0 + 44], [x1 - 30, z0 + 44]]], ["bed", [[x0 + 36, z1 - 26]]]])


## Steppe riders: the horse lines: a great felt tent for the herdsman, two long lines under awnings on either hand, foals' ropes, the milk skins.
func _horse_lines() -> void:
	var zt := 60
	var r := 52.0
	var up := 5 if rooms >= 1 else 0            # one stooped under its eaves
	_felt(cx, zt, r, 28 + up, 34, 3)
	_yurt_door(cx, zt, int(r), 32 + up)
	for ix in range(0, w):                                                  # packed ground before it
		for iz in range(zt + int(r) + 1, d - 4):
			if absi(ix - cx) < 88 and not filled(ix, 0, iz):
				put(ix, 0, iz, &"path" if VoxelVolume.hash3(ix / 4, 1, iz / 4) > 0.3 else &"turf")
				put(ix, -1, iz, &"dirt")
	for s: int in [-1, 1]:
		var xa: int = cx + s * 74
		var z0 := zt + 30
		var z1 := d - 12
		for z in range(z0, z1 + 1, 24):
			for dx: int in [-12, 12]:
				post(xa + dx, -5, z, 40 - (3 if dx * s > 0 else 0), 1, &"oak")
		for iz2 in range(z0 - 3, z1 + 4):
			for ix2 in range(xa - 15, xa + 16):
				if iz2 < d and ix2 >= 0 and ix2 < w:
					var sag := int(round(3.0 * sin(float(posmod(iz2 - z0, 24)) / 24.0 * PI)))
					cloth(ix2, 42 - sag - (3 if (ix2 - xa) * s > 6 else 0), iz2, 0 if posmod(iz2 - z0, 24) < 12 else 2)
		rod(Vector3(xa, 17, z0), Vector3(xa, 17, z1), 0.9, &"rope")              # the line itself, halters on it
		for z3 in range(z0, z1 + 1, 24):
			post(xa, -4, z3, 18, 1, &"oak")
		for z4 in range(z0 + 12, z1, 24):
			box(xa, 9, z4, xa, 16, z4, &"belt")
			box(xa - 2, 8, z4, xa + 2, 9, z4, &"belt")
		for z5 in range(z0 + 6, z1 - 8, 48):
			_trough(xa + s * 6 - 4, z5, xa + s * 6 + 4, z5 + 18, 1, &"plank")
	# the tent's inside: a hearth, saddles on their trees, felt to sleep on
	_fire(cx, 1, zt - 32, 6, 6)
	_bed(cx - 38, zt - 26, 1, &"rug")
	for k in 3:
		var sx := cx + 30
		var sz := zt - 26 + k * 12
		post(sx, 1, sz, 8, 1, &"oak")
		box(sx - 5, 9, sz - 3, sx + 5, 12, sz + 3, &"belt")
		box(sx - 5, 13, sz - 3, sx - 4, 15, sz + 3, &"oak")
	# the pole with the horse tails at the way in, and the sign on it
	var px := cx - 26
	post(px, -5, d - 16, 66, 1, &"oak")
	drum(px, d - 16, 66, 69, 0.0, 2.6, &"ochre")
	for t in 3:
		var a := float(t) * TAU / 3.0
		rod(Vector3(px, 64, d - 16), Vector3(px + cos(a) * 5.0, 46, d - 16 + sin(a) * 5.0), 0.9, &"hair")
	box(px, 40, d - 16, px + 16, 41, d - 16, &"oak")
	_hung_sign(px + 10, 39, d - 16, HORSESHOE, {"o": IRON}, &"linen")
	uses.append_array([["hearth", [[cx, zt - 16]]], ["tack", [[cx + 14, zt - 8]]], ["bed", [[cx - 14, zt - 10]]]])


# ------------------------------------------------------------------ the rich farm

## Hearthfolk: the manor farm: house, byre and barn round a yard, a gate through the front wall, a dovecote, the well, a midden.
func _manor_farm() -> void:
	var g: StringName = &"thatch" if wealth < 3 else &"tile"
	var hz1 := 84                                                        # the house across the back
	_walls(64, 10, w - 65, hz1, 42, 96, 8, &"frame", &"plank")
	_gable(64, 10, w - 65, hz1, 42, 96, 8, g)
	doorway(cx, 1, hz1 - 4, hz1, 20, 34, &"dpaint")
	_gable(cx - 15, hz1 - 2, cx + 15, hz1 + 12, 38, 54, 2, g, false)
	clear(cx - 11, 1, hz1 + 1, cx + 11, 37, hz1 + 14)
	for x: int in [cx - 13, cx + 13]:
		post(x, -4, hz1 + 11, 39, 1, &"oak")
	for x2: int in [cx - 58, cx - 36, cx + 36, cx + 58]:
		window(x2, 14, hz1, 10, 13, &"oak")
	box(w - 76, 1, 34, w - 68, 104, 56, &"brick")                          # hearth and stack
	clear(w - 76, 1, 38, w - 72, 18, 52)
	_fire(w - 74, 1, 45, 2, 6)
	_table(cx - 14, 16, cx + 30, 23, 1, false)
	_bench(cx - 14, 26, cx + 30, 29)
	for b: int in [70, 86]:
		_bed(b, 15, 1, &"rug")
	_shelves(cx - 40, cx - 20, 14, 1, 1, 2)
	_barrel(74, 1, 74)
	_lantern(cx, 36, 56)
	# the byre down the west side, its doors on the yard; the barn down the east, a great door and the sheaves in it
	for side: int in [-1, 1]:
		var xa: int = 10 if side < 0 else w - 71
		var xb: int = 70 if side < 0 else w - 11
		var za := 100
		var zb := d - 26
		_walls(xa, za, xb, zb, 30 if side < 0 else 38, 72 if side < 0 else 86, 6, &"frame" if side < 0 else &"plank", &"cobble" if side < 0 else &"path", false)
		_gable(xa, za, xb, zb, 30 if side < 0 else 38, 72 if side < 0 else 86, 6, g, false)
		var face: int = xb if side < 0 else xa
		var dw: int = 9 if side < 0 else 20
		var dh: int = 27 if side < 0 else 36
		for zc: int in ([za + 28, zb - 30] if side < 0 else [(za + zb) / 2]):
			for iz in range(zc - dw - 2, zc + dw + 3):
				for iy in range(1, dh + 3):
					for t in 4:
						var xq := face + side * t
						if absi(iz - zc) <= dw and iy <= dh:
							gone(xq, iy, iz)
						elif t == 0:
							put(xq, iy, iz, &"oak")
					if iy <= dh:                                     # the eave cut back over a door
						for o in range(1, 8):
							if absi(iz - zc) <= dw:
								gone(face - side * o, iy, iz)
	for k in 5:                                                          # stalls in the byre
		box(16, 1, 112 + k * 26, 40, 14, 113 + k * 26, &"plank")
		box(14, 1, 116 + k * 26, 20, 7, 132 + k * 26, &"oak")
		box(15, 8, 117 + k * 26, 19, 8, 131 + k * 26, &"hay")
	for k2 in 6:                                                         # sheaves
		_hayrick(w - 26, 116 + k2 * 21, 9, 22 + (k2 % 3) * 6)
	_sack(w - 58, 1, 112)
	_sack(w - 50, 1, 112, &"straw")
	# the yard: wall and gate, pump trough, midden, a cart, hens' ladder; the dovecote stands by the gate
	_yard(12, hz1 + 1, w - 13, d - 9)
	_yard_wall(10, hz1 + 1, w - 11, d - 8, 20, &"found", 48, 4, &"oak")
	for gx: int in [cx - 29, cx + 29]:
		box(gx - 4, -5, d - 13, gx + 4, 34, d - 6, &"ashlar")
		box(gx - 5, 35, d - 14, gx + 5, 37, d - 5, &"slab")
		drum(gx, d - 10, 38, 43, 0.0, 3.0, &"ashlar")
	for s2: int in [-1, 1]:                                              # the gate's leaves, both thrown open inward
		box(cx + s2 * 24, 3, d - 32, cx + s2 * 24 + 1, 24, d - 13, &"plank")
		post(cx + s2 * 24, 0, d - 14, 26, 1, &"oak")
		post(cx + s2 * 24, 0, d - 32, 4, 1, &"oak")
	var dx := cx + 50
	var dz := d - 46
	drum(dx, dz, -5, 62, 9.0, 14.0, &"ashlar", true)
	for r in 3:
		for a in 10:
			var ang := (float(a) + 0.5 * float(r % 2)) * TAU / 10.0
			var hx := dx + roundi(cos(ang) * 13.4)
			var hz := dz + roundi(sin(ang) * 13.4)
			box(hx - 1, 40 + r * 7, hz - 1, hx + 1, 42 + r * 7, hz + 1, &"dark")
	round_roof(dx, dz, 18.0, 4, g, func(q: float) -> float: return 90.0 - q * 1.55)
	drum(dx, dz, 90, 95, 0.0, 1.6, &"whitewash")
	drum(cx - 34, 128, -5, 11, 6.0, 9.0, &"cobble", true)                       # the well
	drum(cx - 34, 128, 6, 6, 0.0, 6.0, &"tunic")
	for px: int in [cx - 43, cx - 25]:
		post(px, 0, 128, 41, 1, &"oak")
	_gable(cx - 44, 120, cx - 24, 136, 33, 43, 2, g)
	box(cx - 34, 13, 128, cx - 34, 33, 128, &"rope")
	_trough(cx - 48, 146, cx - 20, 155)
	_cart(cx - 50, 176)
	_hayrick(cx + 46, 118, 12, 26, 0)
	uses.append_array([["table", [[cx, 40]]], ["hearth", [[w - 86, 45]]], ["bed", [[78, 50]]]])


## Fjordfolk: the tun: the long house of logs, the storehouse on its stone feet, the barn with a bridge up to its loft, birch poles for the gate.
func _fjord_farm() -> void:
	var hz1 := 82
	_walls(40, 14, w - 41, hz1, 32, 86, 9, &"logwall", &"plank", true, 4, 0.86)
	_gable(40, 14, w - 41, hz1, 32, 86, 9, &"turf", true, 0.86)
	doorway(cx, 1, hz1 - 4, hz1, 20, 32, &"rpaint")
	_gable(cx - 16, hz1 - 2, cx + 16, hz1 + 13, 36, 52, 2, &"turf", false)
	clear(cx - 12, 1, hz1 + 1, cx + 12, 35, hz1 + 15)
	for x: int in [cx - 14, cx + 14]:
		post(x, -4, hz1 + 12, 37, 1, &"rpaint")
	for s: int in [-1, 1]:
		var gx: int = 31 if s < 0 else w - 32
		_beast(clampi(gx - s * 4, 16, w - 17), 88, 48, s)
		for x2: int in [cx + s * 34, cx + s * 58]:
			window(x2, 13, hz1, 8, 9, &"oak")
	_fire(cx + 2, 1, 30, 18, 4)
	box(48, 1, 19, 58, 6, 70, &"plank")
	box(49, 7, 20, 57, 7, 69, &"rug")
	_table(w - 88, 20, w - 60, 28, 1, false)
	_barrel(w - 52, 1, 72)
	_barrel(w - 52, 1, 60)
	_bed(66, 19, 1, &"tunic")
	# the stabbur, west: on four stones, broader above than below
	for a: int in [22, 62]:
		for b: int in [116, 154]:
			box(a - 3, -5, b - 3, a + 3, 9, b + 3, &"drystone")
			box(a - 5, 10, b - 5, a + 5, 11, b + 5, &"slab")
	box(18, 12, 112, 66, 14, 158, &"oak")
	for iz in range(110, 161):
		for ix in range(16, 69):
			var e := mini(mini(ix - 16, 68 - ix), mini(iz - 110, 160 - iz))
			for y in range(15, 64):
				var in_low := e >= 3 and e < 6 and y < 36
				if in_low or (e < 3 and y >= 36):
					shade(ix, y, iz, &"logwall", 3 if posmod(y, 5) == 0 else (y / 5) % 3)
			if e < 6:
				put(ix, 36, iz, &"oak")
	_walls_gable(16, 110, 68, 160, 64, 92, 6)
	_gable(16, 110, 68, 160, 62, 92, 6, &"turf")
	for iy in range(15, 34):                                          # its door is to the yard, three steps stand before it
		for iz2 in range(128, 143):
			for t in 3:
				gone(65 - t, iy, iz2)
			put(63, iy, iz2, &"rpaint")
	for st in 3:
		box(72 + st * 5, 0, 128, 76 + st * 5, 10 - st * 4, 142, &"slab")
	# the barn, east: logs below, boards above, the earth bridge to its loft door
	var bx0 := w - 78
	var bx1 := w - 15
	var bz1 := d - 52
	_walls(bx0, 104, bx1, bz1, 52, 96, 7, &"logwall", &"cobble", false)
	_gable(bx0, 104, bx1, bz1, 52, 96, 7, &"turf", false)
	box(bx0 + 4, 30, 108, bx1 - 4, 31, bz1 - 4, &"plank")
	for iz3 in range(bz1 - 3, bz1 + 1):
		for ix3 in range((bx0 + bx1) / 2 - 14, (bx0 + bx1) / 2 + 15):
			for iy3 in range(32, 62):
				gone(ix3, iy3, iz3)
	for k in 42:                                                       # the ramp
		box((bx0 + bx1) / 2 - 15, -4, bz1 + 1 + k, (bx0 + bx1) / 2 + 15, int(31.0 * (1.0 - float(k) / 41.0)), bz1 + 1 + k, &"turf" if k > 3 else &"plank")
	for h2 in 3:
		_hayrick(bx0 + 16 + h2 * 16, 122, 9, 18, 32)
	for iy4 in range(1, 28):                                            # the beasts' door on the yard, the eave above it
		for iz4 in range(130, 149):
			for t2 in 4:
				gone(bx0 + t2, iy4, iz4)
	for k2 in 3:
		box(bx1 - 26, 1, 112 + k2 * 24, bx1 - 5, 14, 113 + k2 * 24, &"plank")
	# the yard and its fence of slanted birch, a hay rack, a whetstone, a boat under repair
	_yard(12, hz1 + 1, w - 13, d - 9, &"turf")
	for iz5 in range(hz1 + 10, d - 8):                                       # the trodden way from the gate to the door
		for ix5 in range(cx - 9, cx + 10):
			if not filled(ix5, 1, iz5):
				put(ix5, 0, iz5, &"path")
	for x5 in range(14, w - 14, 7):
		if absi(x5 - cx) > 24 and not filled(x5, 2, d - 9):
			rod(Vector3(x5, -3, d - 9), Vector3(mini(x5 + 9, w - 4), 17, d - 9), 0.8, &"goak")
	for seg: Array in [[14, cx - 25], [cx + 25, w - 14]]:
		rod(Vector3(int(seg[0]), 9, d - 9), Vector3(int(seg[1]), 9, d - 9), 0.8, &"goak")
	for gx2: int in [cx - 25, cx + 25]:
		post(gx2, -5, d - 9, 46, 2, &"rpaint")
		box(gx2 - 3, 47, d - 12, gx2 + 3, 50, d - 6, &"ochre")
	_rail_posts(24, 186, 60, 186, 1, 26)
	box(26, 8, 183, 58, 24, 189, &"hay")
	_cart(cx + 34, 178)
	uses.append_array([["hearth", [[cx, 44]]], ["table", [[w - 74, 42]]], ["bed", [[72, 54]]]])


## Imperial: the country house that lives by its land: a court with a portico, the press and its jars, a tower over the gate wing, vines before it.
func _villa_farm() -> void:
	var wall: StringName = &"ochre" if rnd(4) < 0.4 else &"whitewash"
	var hz1 := 78
	for part: Array in [[14, 12, w - 15, hz1, 44, 74, true], [14, hz1 + 4, 70, d - 58, 36, 62, false], [w - 71, hz1 + 4, w - 15, d - 58, 36, 62, false]]:
		_walls(part[0], part[1], part[2], part[3], part[4], part[5], 6, wall, &"slab", part[6])
		for iz in range(int(part[1]), int(part[3]) + 1):                      # the red foot of the walls
			for ix in range(int(part[0]), int(part[2]) + 1):
				if mini(mini(ix - int(part[0]), int(part[2]) - ix), mini(iz - int(part[1]), int(part[3]) - iz)) == 0:
					box(ix, 0, iz, ix, 10, iz, &"rpaint")
		_gable(part[0], part[1], part[2], part[3], part[4], part[5], 6, &"tile", part[6])
	# the portico along the house
	for k in 7:
		if k != 3:
			_column(84 + k * (w - 168) / 6, hz1 + 18, 0, 34, 2)
	box(78, 35, hz1 + 15, w - 79, 38, hz1 + 21, &"oak")
	for iz2 in range(hz1 - 1, hz1 + 25):
		for ix2 in range(74, w - 74):
			var y := 47 - (iz2 - hz1) * 9 / 24
			for yy in range(y - 2, y + 1):
				shade(ix2, yy, iz2, &"tile", 2 if posmod(ix2, 5) < 2 else 0)
	doorway(cx, 1, hz1 - 4, hz1, 20, 33, &"ashlar")
	for x: int in [cx - 48, cx - 28, cx + 28, cx + 48]:
		window(x, 16, hz1, 7, 12, &"ashlar")
	# the house: a couch at the table, the family's shrine, beds
	_table(cx - 16, 24, cx + 16, 34, 1, false)
	for s: int in [-1, 1]:
		box(cx + s * 28 - 5, 1, 22, cx + s * 28 + 5, 6, 38, &"rpaint")
	box(30, 1, 40, 38, 24, 54, &"whitewash")
	put(39, 14, 47, &"lamp")
	_bed(w - 34, 18, 1, &"rug")
	_bed(w - 52, 18, 1, &"rug")
	_fire(cx + 60, 1, 62, 5, 5)
	# the wings: the press and the jars sunk to their necks; the hands' room and the ox
	for sd2: int in [-1, 1]:
		var face: int = 70 if sd2 < 0 else w - 71
		for zc: int in [118, 158]:
			for iz3 in range(zc - 10, zc + 11):
				for iy in range(1, 29):
					for t in 4:
						gone(face + sd2 * t, iy, iz3)
	for a in 2:
		for b in 5:
			drum(28 + a * 16, 96 + b * 13, 1, 7, 2.6, 5.4, &"pot")
	box(24, 1, 166, 52, 5, 186, &"ashlar")
	box(36, 6, 174, 40, 30, 178, &"oak")
	box(20, 26, 175, 58, 29, 177, &"oak")
	for m in 2:
		box(w - 38, 1, 96 + m * 34, w - 20, 7, 100 + m * 34, &"oak")
		box(w - 37, 8, 97 + m * 34, w - 21, 8, 99 + m * 34, &"hay")
	_bed(w - 36, 160, 1, &"tunic")
	# a tower on the west wing
	for iy2 in range(36, 92):
		for iz4 in range(d - 92, d - 57):
			for ix4 in range(14, 50):
				if mini(mini(ix4 - 14, 49 - ix4), mini(iz4 - (d - 92), d - 58 - iz4)) < 4:
					put(ix4, iy2, iz4, wall)
	box(14, 70, d - 92, 49, 71, d - 58, &"ashlar")
	for wx: int in [24, 39]:
		window(wx, 76, d - 58, 6, 10, &"ashlar")
	for t2 in 22:
		if t2 < 18:
			box(8 + t2, 92 + t2 / 2, d - 98 + t2, 55 - t2, 93 + t2 / 2, d - 52 - t2, &"tile")
	# the court with its round basin; the wall to the road, the gate, and the vines on their stakes before it
	_yard(71, hz1 + 1, w - 72, d - 58, &"sand")
	drum(cx + 38, 140, 0, 5, 0.0, 14.0, &"ashlar")
	drum(cx + 38, 140, 5, 5, 0.0, 11.5, &"tunic")
	drum(cx + 38, 140, 6, 14, 0.0, 2.0, &"whitewash")
	for ix5 in range(71, w - 71):
		for iz5 in range(d - 62, d - 57):
			var q := float(ix5 - cx) / 22.0
			for y5 in range(-5, 34 if absf(q) > 1.6 else 46):
				if absf(q) >= 1.0 or y5 > 24 + int(sqrt(1.0 - q * q) * 12.0) or y5 < 1:
					put(ix5, y5, iz5, wall if y5 > 10 else &"rpaint")
			box(ix5, 34 if absf(q) > 1.6 else 46, iz5, ix5, 35 if absf(q) > 1.6 else 47, iz5, &"tile")
	for r in 3:
		var vz := d - 44 + r * 15
		for vx in range(14, w - 14):
			if absi(vx - cx) < 20:
				continue
			put(vx, 0, vz, &"dirt")
			put(vx, -1, vz, &"dirt")
			if posmod(vx - 14, 14) == 0:
				post(vx, -4, vz, 18, 0, &"goak")
			box(vx, 11, vz, vx, 11, vz, &"rope")
			if VoxelVolume.hash3(vx / 2, r, 9) > 0.35:
				var up := int(VoxelVolume.hash3(vx, r, 3) * 7.0)
				box(vx, 10, vz - 1, vx, 12 + up, vz + 1, &"leaf")
				if VoxelVolume.hash3(vx, r, 8) > 0.8:
					put(vx, 9, vz + 1, &"rug")
	for iz6 in range(d - 57, d - 2):
		for ix6 in range(cx - 12, cx + 13):
			put(ix6, 0, iz6, &"sand")
			put(ix6, -1, iz6, &"dirt")
	uses.append_array([["table", [[cx, 46]]], ["hearth", [[cx + 44, 62]]], ["bed", [[w - 40, 54]]]])


## The gable triangles of a log house whose walls were raised by hand.
func _walls_gable(x0: int, z0: int, x1: int, z1: int, eave: int, ridge: int, over: int) -> void:
	for x: int in [x0, x1]:
		for iz in range(z0, z1 + 1):
			for y in range(eave, _under(x0, z0, x1, z1, eave - 2, ridge, over, true, x, iz) + 1):
				for t in 3:
					shade(x + (t if x == x0 else -t), y, iz, &"logwall", 3 if posmod(y, 5) == 0 else (y / 5) % 3)
	for z: int in [z0, z1]:
		for ix in range(x0, x1 + 1):
			for y2 in range(eave - 2, _under(x0, z0, x1, z1, eave - 2, ridge, over, true, ix, z) + 1):
				shade(ix, y2, z, &"logwall", 0)


# ------------------------------------------------------------------ the general store of the other peoples

## Fjordfolk: a boat shed that sells: tarred boards under turf, half of its gable end let down for a counter, a prow over the door.
func _fjord_store() -> void:
	var x0 := 14
	var x1 := w - 15
	var z0 := 10
	var z1 := 96
	_walls(x0, z0, x1, z1, 30, 84, 9, &"logwall", &"plank", false, 4, 0.9)
	_gable(x0, z0, x1, z1, 30, 84, 9, &"turf", false, 0.9)
	doorway(cx, 1, z1 - 4, z1, 20, 32, &"rpaint")
	for s: int in [-1, 1]:
		rod(Vector3(cx - s * 50, 30, z1 + 9), Vector3(cx + s * 5, 90, z1 + 9), 1.3, &"rpaint")
	rod(Vector3(cx, 80, z1 + 4), Vector3(cx, 96, z1 + 12), 1.8, &"oak")
	rod(Vector3(cx, 96, z1 + 12), Vector3(cx, 98, z1 + 18), 1.5, &"oak")
	put(cx, 98, z1 + 19, &"ochre")
	_hatch(cx + 34, 13, 11, z1, 4, &"oak")
	window(cx - 32, 13, z1, 10, 10, &"oak")
	post(cx - 17, 0, z1 + 8, 44, 1, &"oak")
	_sign(cx - 17, 41, z1 + 9, SCALES, {"o": &"ochre"}, &"rpaint")
	_barrel(cx - 32, 0, z1 + 7)
	for k in 5:                                                    # stockfish on a pole
		box(cx + 20 + k * 6, 26 + 6, z1 + 4, cx + 22 + k * 6, 40, z1 + 4, &"linen")
	box(cx + 16, 41, z1 + 4, cx + 48, 41, z1 + 4, &"oak")
	for px: int in [cx + 16, cx + 48]:
		post(px, 0, z1 + 4, 41, 0, &"oak")
	_shelves(x0 + 8, x1 - 8, z0 + 4, 1, 1, 2)
	_counter(cx - 32, z0 + 20, cx + 32, z0 + 25, 1)
	_fire(x0 + 12, 1, z1 - 18, 4, 4)
	drum(x1 - 12, z0 + 36, 1, 4, 1.6, 5.0, &"rope")
	drum(x1 - 12, z0 + 36, 5, 7, 1.8, 4.4, &"rope")
	_barrel(x1 - 12, 1, z0 + 50)
	uses.append_array([["counter", [[cx, z0 + 36]]], ["hatch", [[cx + 34, z1 - 14]]], ["hearth", [[x0 + 26, z1 - 22]]]])


## An opening in a front wall with a board let down before it, goods upon it. `x` its middle, `y` the board's height over the ground.
func _hatch(x: int, half: int, y: int, z: int, thick: int, wood: StringName, foot := 0) -> void:
	for ix in range(x - half, x + half + 1):
		for iy in range(y + 1, y + 17):
			for t in thick:
				gone(ix, iy, z - t)
	box(x - half - 2, y, z - thick + 1, x + half + 2, y, z + 7, &"plank")
	box(x - half - 2, y - 1, z - thick + 1, x + half + 2, y - 1, z + 7, wood)
	for px: int in [x - half - 1, x + half + 1]:
		post(px, foot, z + 6, y - 1, 0, wood)
	var goods: Array[StringName] = [&"linen", &"straw", &"rpaint", &"ochre", &"tunic"]
	var k := 0
	for gx in range(x - half + 3, x + half - 2, 7):
		_sack_low(gx, y + 1, z + 3, goods[posmod(k + sd, goods.size())])
		k += 1


## Imperial: a taberna: a wide arch to the street with a marble counter in it, jars sunk in its top, two rooms of the block over it.
func _taberna() -> void:
	var x0 := 10
	var x1 := w - 11
	var z0 := 8
	var z1 := 88
	var up: StringName = &"ochre" if rnd(4) < 0.5 else &"rosewash"
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			if e < 4:
				for y in range(-6, 90):
					if y < 44:
						stone(ix, y, iz, &"brick", ix + iz, 4, 9)
					else:
						put(ix, y, iz, &"ashlar" if y in [44, 45, 88, 89] else up)
			else:
				put(ix, 0, iz, &"slab")
				put(ix, -1, iz, &"found")
				put(ix, 44, iz, &"plank")
				put(ix, 89, iz, &"plank")
	_tiles(x0 - 6, z0 - 6, x1 + 6, z1 + 6, func(ix: int, iz: int) -> float:
		return 87.0 + float(mini(mini(ix - x0 + 6, x1 + 6 - ix), mini(iz - z0 + 6, z1 + 6 - iz))) * 0.42)
	doorway(cx - 28, 1, z1 - 3, z1, 20, 33, &"ashlar", true)
	var a := cx + 20                                                  # the shop's arch
	for ix2 in range(a - 26, a + 27):
		var q := float(ix2 - a) / 27.0
		for y2 in range(12, 26 + int(sqrt(1.0 - q * q) * 14.0)):
			for t in 4:
				gone(ix2, y2, z1 - t)
	box(a - 26, 1, z1 - 7, a + 26, 12, z1 + 1, &"whitewash")
	box(a - 27, 13, z1 - 8, a + 27, 13, z1 + 2, &"ashlar")
	for k in 4:                                                       # the jars' mouths
		drum(a - 20 + k * 13, z1 - 3, 13, 14, 1.6, 4.0, &"pot")
		put(a - 20 + k * 13, 13, z1 - 3, [&"straw", &"rpaint", &"ochre", &"tunic"][k])
	_awning(a - 28, x1 + 4, 42, z1 + 1, z1 + 16, 0, 2)
	for x: int in [cx - 36, cx - 12, cx + 12, cx + 36]:
		window(x, 56, z1, 8, 16, &"ashlar")
	_sign(cx - 44, 40, z1 + 1, SCALES, {"o": &"ochre"}, &"rpaint")
	_shelves(x0 + 6, x1 - 6, z0 + 4, 1, 1, 3)
	_counter(cx - 26, z0 + 15, cx + 40, z0 + 19, 1)
	for j in 3:                                                       # amphorae in a rack
		drum(x1 - 10, z0 + 34 + j * 9, 1, 12, 0.0, 3.4, &"pot")
		drum(x1 - 10, z0 + 34 + j * 9, 13, 17, 0.0, 1.4, &"pot")
	_lantern(cx, 32, 50)
	uses.append_array([["counter", [[cx, z0 + 34]]], ["shop's arch", [[a, z1 - 18]]]])


## Wellfolk: a deep shop under a wind scoop: one tall arch with its shutters back, carpets over the wall, spice in cones on a tiled bench.
func _spice_store() -> void:
	var g := _mud_wall()
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := d - 26
	_mud_house(x0, z0, x1, z1, 50, g)
	clear(x0 + 4, 1, z0 + 4, x1 - 4, 45, z1 - 4)
	for y in range(47, 80):                                           # the scoop on the roof, open to the sea wind
		for iz in range(16, 37):
			for ix in range(x1 - 36, x1 - 13):
				var e := mini(mini(ix - x1 + 36, x1 - 14 - ix), mini(iz - 16, 36 - iz))
				if e < 3 and not (iz > 33 and y > 58 and y < 74 and e < 3 and ix > x1 - 33 and ix < x1 - 17):
					put(ix, y, iz, g)
	box(x1 - 37, 80, 15, x1 - 13, 82, 38, g)
	doorway(cx, 1, z1 - 4, z1, 24, 38, &"tunic", true)
	for ix2 in range(cx - 17, cx + 18):
		for y2 in range(1, 46):
			if filled(ix2, y2, z1) and (absi(ix2 - cx) > 13 or y2 > 40):
				put(ix2, y2, z1, &"bluewash" if posmod(ix2 + y2, 4) < 2 else &"tunic")
	for s: int in [-1, 1]:
		var bx: int = cx + s * 38
		box(bx - 16, 0, z1 + 1, bx + 16, 9, z1 + 12, &"bluewash")          # the bench
		box(bx - 17, 10, z1 + 1, bx + 17, 10, z1 + 13, &"whitewash")
		for k in 3:
			for c in 6:                                                 # cones of spice in their bowls
				drum(bx - 10 + k * 10, z1 + 7, 11 + c, 11 + c, 0.0, 3.8 - float(c) * 0.7, [&"ochre", &"rpaint", &"straw", &"brick", &"turf", &"soil"][k + (3 if s > 0 else 0)])
		box(bx - 12, 18, z1 + 1, bx + 12, 40, z1 + 1, &"rug")               # a carpet hung over the wall
		for ix3 in range(bx - 12, bx + 13):
			for y3 in range(18, 41):
				var e2 := mini(mini(ix3 - bx + 12, bx + 12 - ix3), mini(y3 - 18, 40 - y3))
				shade(ix3, y3, z1 + 1, &"rug", 2 if e2 < 2 else (1 if e2 < 5 else (0 if absi(ix3 - bx) + absi(y3 - 29) > 5 else 2)))
	for iz2 in range(z1 + 1, z1 + 22):                                  # cloth across the whole front
		for ix4 in range(x0 + 2, x1 - 1):
			cloth(ix4, 48 - (iz2 - z1) / 4, iz2, 1 if posmod(ix4, 18) < 9 else 0)
	for px: int in [x0 + 3, cx - 20, cx + 20, x1 - 3]:
		post(px, 0, z1 + 20, 42, 1, &"wood")
	_sign(cx + 21, 41, z1 + 6, SCALES, {"o": &"ochre"}, &"tunic")
	box(cx + 21, 43, z1 + 1, cx + 21, 44, z1 + 8, IRON)
	_shelves(x0 + 8, x1 - 8, z0 + 4, 1, 1, 3)
	_counter(cx - 36, z0 + 19, cx + 30, z0 + 23, 1)
	rug(x0 + 20, 1, z1 - 22, 11, 11)
	box(x0 + 5, 1, z1 - 30, x0 + 9, 5, z1 - 14, &"rpaint")
	_fire(x1 - 16, 1, z1 - 22, 4, 4)
	_lantern(cx, 34, 60)
	uses.append_array([["counter", [[cx, z0 + 34]]], ["carpet", [[x0 + 24, z1 - 22]]]])


## Steppe riders: the trader's tent: felt on its hoops, one side rolled up over a long trestle, bales by the wheel of his wagon.
func _trade_tent() -> void:
	var zt := 62
	var r := 48.0
	_felt(cx - 18, zt, r, 32, 32, 3)
	_yurt_door(cx - 18, zt, int(r), 32)
	clear(cx - 30, 1, zt + int(r) + 2, cx - 6, 36, zt + int(r) + 3)              # its door rug stays inside: people come and go here
	for ix in range(cx + 32, w - 4):                                     # the awning at its side
		for iz in range(zt - 26, zt + 44):
			if ix < w and iz < d:
				cloth(ix, 40 - (ix - cx - 32) / 5, iz, 0 if posmod(iz, 16) < 8 else 2)
	for z: int in [zt - 24, zt + 8, zt + 42]:
		post(w - 6, 0, z, 34, 1, &"oak")
		post(cx + 34, 0, z, 38, 1, &"oak")
	_table(cx + 44, zt - 18, cx + 54, zt + 34, 0, false)
	for k in 6:
		_sack_low(cx + 49, 12, zt - 13 + k * 8, [&"linen", &"rug", &"straw", &"belt", &"rpaint", &"ochre"][k])
	for b in 3:                                                          # bales
		box(cx + 36, 0 + b * 7, zt - 24 + b * 2, cx + 46, 6 + b * 7, zt - 16 - b, [&"belt", &"linen", &"rug"][b])
	post(cx + 12, 0, zt + int(r) + 14, 46, 1, &"oak")
	_sign(cx + 12, 43, zt + int(r) + 15, SCALES, {"o": &"ochre"}, &"linen")
	_table(cx - 44, zt - 34, cx + 8, zt - 27, 1, false)
	for j in 5:
		box(cx - 41 + j * 10, 13, zt - 33, cx - 36 + j * 10, 14 + j % 3, zt - 28, [&"rug", &"ochre", &"tunic", &"belt", &"linen"][j])
	_fire(cx - 46, 1, zt + 2, 4, 4)
	rug(cx - 18, 1, zt + 14, 12, 14)
	for c in 2:
		box(cx + 14, 1, zt - 12 + c * 14, cx + 24, 9, zt - 4 + c * 14, &"oak")
	uses.append_array([["counter", [[cx - 18, zt - 14]]], ["hearth", [[cx - 34, zt + 6]]]])


## Canopy kin: a landing among the trees: a deck on posts, half of it house with a horned roof, half of it shop floor under leaves.
func _canopy_store() -> void:
	var y := 26
	var z1 := 112
	for x in range(14, w - 10, 30):
		for z in range(14, z1, 28):
			post(x, -8, z, y - 1, 2, &"trunk")
	for iz in range(8, z1 + 1):
		for ix in range(8, w - 8):
			shade(ix, y, iz, &"plank", posmod(iz / 5, 3))
			put(ix, y - 1, iz, &"goak")
	var hx0 := cx - 42
	var hx1 := cx + 42
	for iz2 in range(14, 87):
		for ix2 in range(hx0, hx1 + 1):
			if mini(mini(ix2 - hx0, hx1 - ix2), mini(iz2 - 14, 86 - iz2)) < 3:
				for yy in range(y + 1, y + 40):
					shade(ix2, yy, iz2, &"rug" if yy in [y + 4, y + 5, y + 33, y + 34] else &"goak", posmod((ix2 + iz2) / 4, 2))
	_saddle(2, 108, 56, y + 34, y + 62, 30, &"reedthatch")
	for s: int in [-1, 1]:
		for zg: int in [2, 108]:
			rod(Vector3(cx, y + 90, zg), Vector3(cx + s * 9, y + 101, clampi(zg + (5 if zg > 50 else -1), 1, d - 2)), 1.3, &"whitewash")
	clear(hx0 + 3, y + 1, 17, hx1 - 3, y + 33, 83)
	doorway(cx, y + 1, 83, 86, 20, 31, &"rpaint")
	_hatch(cx + 28, 9, y + 11, 86, 3, &"goak", y + 1)
	_hatch(cx - 28, 9, y + 11, 86, 3, &"goak", y + 1)
	_rail(8, 8, w - 9, z1, y, cx - 14, cx + 14)
	steps(cx, z1 + 1, y + 1, 10, &"trunk")
	for f in 6:                                                          # fruit and gourds hung along the eave
		var fx := cx - 50 + f * 20
		if absi(fx - cx) > 13:
			post(fx, y + 1, 102, y + 46, 0, &"trunk")
			drum(fx + 2, 102, y + 28, y + 32, 0.0, 2.6, [&"ochre", &"rpaint", &"turf"][f % 3])
	post(cx - 15, y + 1, 105, y + 42, 1, &"rpaint")
	_sign(cx - 15, y + 40, 106, SCALES, {"o": &"ochre"}, &"rpaint")
	_shelves(hx0 + 7, hx1 - 7, 17, y + 1, 1, 2)
	_counter(cx - 26, 29, cx + 24, 32, y + 1)
	_barrel(hx0 + 9, y + 1, 40)
	uses.append_array([["counter", [[cx, 42]]], ["hatch", [[cx + 24, 72]]]])


## Hedgefolk: a shop in a mound, its round window as wide as its door, a bench of cheeses under a blind, a crooked pipe.
func _burrow_store() -> void:
	var wall: StringName = [&"rosewash", &"plast", &"ochre"][int(rnd(13) * 2.99)]
	_mound(82.0, 58.0, 54, 58, 102)
	_burrow_room(26, 100, 48, 6 if rooms >= 1 else 0)
	_burrow_front(102, 68, 44, wall)
	_hobbit_door(cx - 30, 102)
	var b := cx + 36                                                     # the shop's own round window, open, and its bench
	_round(b, 22, 102, 14, &"dpaint", false)
	for iy in range(-14, 15):
		for ix in range(-14, 15):
			if ix * ix + iy * iy <= 196:
				for dz in range(-10, 2):
					gone(b + ix, 22 + iy, 102 + dz)
	box(b - 18, 9, 96, b + 18, 11, 110, &"plank")
	for px: int in [b - 16, b + 16]:
		post(px, 0, 109, 8, 1, &"oak")
	for k in 4:
		drum(b - 12 + k * 8, 105, 12, 14, 0.0, 3.4, [&"ochre", &"straw", &"rosewash", &"ochre"][k])
	_awning(b - 18, b + 18, 42, 103, 114, 1, 2)
	_pipe(cx - 46, 40, 40, 62)
	post(cx + 9, 0, 110, 44, 1, &"oak")
	_sign(cx + 9, 41, 111, SCALES, {"o": &"ochre"}, &"dpaint")
	_shelves(cx - 28, cx + 28, 27, 1, 1, 2)
	_counter(cx - 26, 40, cx + 26, 44, 1)
	_fire(cx + 36, 1, 60, 4, 4)
	_barrel(cx - 38, 1, 38 if rooms >= 1 else 50, 4, 9)                  # at the counter's end, off the way in
	uses.append_array([["counter", [[cx, 56]]], ["window", [[b, 84]]], ["hearth", [[cx + 24, 66]]]])


## Forgefolk: a shop cut in the rock: a squared front with a stone counter in its window, bins hewn from the wall, a vent over the lamp oil.
func _hold_store() -> void:
	_crag(2, 2, w - 3, 100, 54, 74)
	_hold_front(102, 58, 50, 22, 34)
	_hold_room(22, 98, 40, 38)
	clear(cx - 10, 1, 92, cx + 10, 34, 104)
	for s: int in [-1, 1]:
		var b: int = cx + s * 42                                          # two openings with their counters
		for iy in range(13, 30):
			var hw := 11 - (iy - 13) / 6
			for ix in range(b - hw, b + hw + 1):
				for dz in range(-10, 1):
					gone(ix, iy, 102 + dz)
		box(b - 14, 9, 94, b + 14, 12, 108, &"basalt")
		box(b - 12, 0, 100, b + 12, 8, 105, &"ashlar")
		for k in 3:
			_sack_low(b + (s * 2 + (k - 1) * 7 if rooms >= 1 else (k - 1) * 8), 13, 105, [&"flint", &"ochre", &"rpaint", &"straw", &"tunic", &"brick"][k + (3 if s > 0 else 0)])
		clear(mini(b - s * 14, b), 13, 86, maxi(b - s * 14, b), 28, 94)
	_vent(cx + 50, 40, 44, 78, 8)
	box(cx - 14, 40, 103, cx - 14, 50, 104, IRON)
	_sign(cx - 14, 40, 103, SCALES, {"o": &"ochre"}, &"basalt")
	for c in 5:                                                           # bins hewn in the back wall
		box(cx - 38 + c * 16, 1, 22, cx - 25 + c * 16, 9, 30, &"ashlar")
		clear(cx - 36 + c * 16, 7, 24, cx - 27 + c * 16, 9, 28)
		box(cx - 36 + c * 16, 6, 24, cx - 27 + c * 16, 7, 28, [&"flint", IRON, &"ochre", &"straw", &"char"][c])
	_counter(cx - 26, 40, cx + 28, 44, 1)
	_fire(cx - 32, 1, 60, 4, 4)
	uses.append_array([["counter", [[cx, 56]]], ["hearth", [[cx - 20, 64]]]])


# ------------------------------------------------------------------ what a town meets in, and what a village shares

## Imperial: the basilica on its forum: a high nave between two aisles of columns, the judge's niche at its end, steps the width of the front;
## law on the dais, money and bargains along the aisles.
func _basilica() -> void:
	var x0 := 14
	var x1 := w - 15
	var z0 := 24
	var z1 := d - 44
	box(x0 - 6, -6, z0 - 6, x1 + 6, 5, z1 + 24, &"ashlar")
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var e := mini(mini(ix - x0, x1 - ix), mini(iz - z0, z1 - iz))
			if e < 5:
				for y in range(6, 54):
					put(ix, y, iz, &"rpaint" if y < 18 else (&"ochre" if y in [18, 48] else &"whitewash"))
			else:
				put(ix, 5, iz, (&"whitewash" if posmod(ix / 8 + iz / 8, 2) == 0 else &"slab") if absi(ix - cx) < 34 else &"slab")
	# the aisles' low roofs, the nave's high one with its row of windows
	_tiles(x0 - 5, z0 - 5, x1 + 5, z1 + 5, func(ix: int, _iz: int) -> float: return 54.0 + float(mini(ix - x0 + 5, x1 + 5 - ix)) * 0.34)
	clear(cx - 32, 40, z0 + 5, cx + 32, 100, z1 - 5)
	for iz2 in range(z0, z1 + 1):
		for s: int in [-1, 1]:
			for t in 4:
				for y2 in range(46, 96):
					var pane := y2 > 74 and y2 < 90 and posmod(iz2 - z0, 20) in [8, 9, 10, 11, 12, 13]
					put(cx + s * (36 - t), y2, iz2, (&"pane" if t == 0 else &"doak") if pane and t < 1 else &"whitewash")
					if pane and t > 0:
						gone(cx + s * (36 - t), y2, iz2)
	for ix2 in range(cx - 36, cx + 37):
		for z2: int in [z0, z0 + 1, z1 - 1, z1]:
			for y3 in range(46, 96 + int(float(36 - absi(ix2 - cx)) * 0.5)):
				put(ix2, y3, z2, &"whitewash")
	_tiles(cx - 42, z0 - 4, cx + 42, z1 + 5, func(ix: int, _iz: int) -> float: return 116.0 - float(absi(ix - cx)) * 0.5)
	for z3 in range(z0 + 22, z1 - 8, 28 if rooms < 1 else 34):                                 # the two rows of columns
		for s2: int in [-1, 1]:
			_column(cx + s2 * 34, z3, 6, 46, 3)
	# the niche and the judge's dais
	for iy in range(6, 54):
		for a in range(-24, 25):
			for b in range(0, 21):
				var q := sqrt(float(a * a + b * b))
				if q <= 24.0:
					if q > 19.5 and z0 - b >= 0:
						put(cx + a, iy, z0 + 4 - b, &"whitewash" if iy > 18 else &"rpaint")
					elif z0 + 4 - b >= 0:
						gone(cx + a, iy, z0 + 4 - b)
	round_roof(cx, z0 + 4, 24.0, 3, &"tile", func(q: float) -> float: return 54.0 + sqrt(maxf(576.0 - q * q, 0.0)) * 0.5)
	clear(cx - 18, 6, z0 - 2, cx + 18, 50, z0 + 8)
	box(cx - 19, 6, z0 - 10, cx + 19, 8, z0 + 14, &"whitewash")
	_high_seat(cx, z0, 9, 1, 1, &"rpaint")
	for s3: int in [-1, 1]:
		drum(cx + s3 * 15, z0 + 10, 9, 30, 0.0, 1.0, IRON)
		box(cx + s3 * 15 - 2, 31, z0 + 8, cx + s3 * 15 + 2, 33, z0 + 12, &"ember")
	# in the aisles: the money changers' tables on one side, scribes on the other
	for k in 3:
		for s4: int in [-1, 1]:
			var tx: int = cx + s4 * 61
			_table(tx - 5, z0 + 40 + k * 28, tx + 5, z0 + 54 + k * 28, 6, false)
			box(tx - 2, 18, z0 + 44 + k * 28, tx + 2, 18 + (k % 2 if s4 < 0 else 0), z0 + 49 + k * 28, &"ochre" if s4 < 0 else &"linen")
	# the front: six columns, a pediment, steps as wide as the porch
	for c: int in [-64, -43, -22, 22, 43, 64]:                              # the way in stays open between the middle two
		_column(cx + c, z1 + 18, 6, 46, 4)
	box(x0 - 3, 47, z1 + 13, x1 + 3, 53, z1 + 23, &"whitewash")
	for iz4 in range(z1 + 1, z1 + 26):
		for ix4 in range(x0 - 5, x1 + 6):
			var top := 54 + int(float(mini(ix4 - x0 + 5, x1 + 5 - ix4)) * 0.3)
			for y4 in range(mini(top - 2, 54), top + 1):
				if y4 > top - 3 or iz4 > z1 + 21:
					if y4 > top - 3:
						shade(ix4, y4, iz4, &"tile", 2 if posmod(ix4, 5) < 2 else 0)
					else:
						put(ix4, y4, iz4, &"whitewash" if posmod(ix4, 9) != 0 else &"ochre")
	doorway(cx, 6, z1 - 5, z1, 30, 42, &"ashlar", true)
	for x2: int in [cx - 52, cx + 52]:
		window(x2, 24, z1, 9, 14, &"ashlar")
	steps(cx, z1 + 25, 6, 60, &"ashlar")
	uses.append_array([["judge's seat", [[cx, z0 + 22]]], ["changers", [[cx - 47, z0 + 60]]], ["scribes", [[cx + 47, z0 + 60]]]])


## Canopy kin: the seat of their realm: four steps of stone with green on their ledges, a stair up the middle, the court on the top under horns.
func _ziggurat_court() -> void:
	var zc := 92
	var tops: Array[int] = [16, 32, 48]
	var halves: Array[int] = [88, 72, 58]
	for t in 3:
		var hf: int = halves[t]
		var y0: int = -6 if t == 0 else tops[t - 1] + 1
		for iz in range(zc - hf + 4, zc + hf - 4 + 1):
			for ix in range(cx - hf, cx + hf + 1):
				var e := mini(hf - absi(ix - cx), hf - 4 - absi(iz - zc))
				for y in range(y0, tops[t] + 1):
					if e < 5:
						stone(ix, y, iz, &"ashlar" if y < tops[t] - 3 else &"drystone", ix + iz, 8, 16)
					elif y > tops[t] - 2:
						put(ix, y, iz, &"slab")
					elif e < 9 or y < y0 + 2:
						put(ix, y, iz, &"found")
				if t < 2 and e > 5 and e < 13:                                # earth and leaves along the ledge
					if VoxelVolume.hash3(ix / 3, t, iz / 3) > 0.35:
						put(ix, tops[t] + 1, iz, &"moss")
						if VoxelVolume.hash3(ix / 2, t + 5, iz / 2) > 0.7:
							box(ix, tops[t] + 2, iz, ix, tops[t] + 3 + int(VoxelVolume.hash3(ix, t, iz) * 5.0), iz, &"leaf")
				if e == 0 and VoxelVolume.hash3(ix / 4, t + 9, iz / 4) > 0.72:          # creepers down the face
					for yy in range(tops[t] - int(VoxelVolume.hash3(ix, 2, iz) * 14.0), tops[t] + 1):
						put(ix, yy, iz, &"moss")
	# the court on the top: walls of carved panels, a steep roof
	var y1 := 49
	var hh := 40
	for iz2 in range(zc - hh, zc + hh - 7):
		for ix2 in range(cx - hh, cx + hh + 1):
			if mini(hh - absi(ix2 - cx), mini(iz2 - zc + hh, zc + hh - 8 - iz2)) < 4:
				for y2 in range(y1, y1 + 42):
					if y2 < y1 + 8 or y2 > y1 + 37:
						stone(ix2, y2, iz2, &"ashlar", ix2 + iz2, 8, 14)
					else:
						shade(ix2, y2, iz2, &"rpaint" if posmod((ix2 + iz2) / 6 + y2 / 6, 2) == 0 else &"ochre", (ix2 + y2) % 3)
	_saddle(zc - hh - 10, zc + hh + 2, 52, y1 + 40, y1 + 66, 26, &"reedthatch")
	for zg: int in [zc - hh - 10, zc + hh + 2]:
		for s: int in [-1, 1]:
			rod(Vector3(cx, y1 + 90, zg), Vector3(cx + s * 11, y1 + 103, zg), 1.4, &"ochre")
	clear(cx - hh + 4, y1, zc - hh + 4, cx + hh - 4, y1 + 40, zc + hh - 12)
	doorway(cx, y1, zc + hh - 11, zc + hh - 8, 26, 36, &"ochre")
	# the stair: from the ground to the court in one flight, a beast in stone at each side of its foot
	var zs := zc + 54
	var yy2 := y1 - 1
	box(cx - 16, 40, zc + 28, cx + 16, y1 - 1, zs, &"slab")
	while yy2 >= 0 and zs < d:
		box(cx - 14, -4, zs, cx + 14, yy2, zs + 2, &"slab")
		clear(cx - 14, yy2 + 1, zs, cx + 14, yy2 + 36, zs + 2)
		for s2: int in [-1, 1]:
			box(cx + s2 * 17 - 2, -4, zs, cx + s2 * 17 + 2, yy2 + 4, zs + 2, &"ashlar")
		yy2 -= 2
		zs += 3
	for s3: int in [-1, 1]:
		box(cx + s3 * 28 - 6, -4, d - 26, cx + s3 * 28 + 6, 7, d - 12, &"drystone")
		vol.fill_blob(Vector3(cx + s3 * 28, Y0 + 14, d - 19), Vector3(6, 7, 7), PackedInt32Array(pal.groups[&"ashlar"]), 0.2, sd)
		drum(cx + s3 * 24, zc + 42, y1, y1 + 8, 0.0, 3.0, &"basalt")
		drum(cx + s3 * 24, zc + 42, y1 + 9, y1 + 11, 0.0, 4.2, &"ember")
	_high_seat(cx, zc - hh + 10, y1, 1, 1, &"ochre")
	rug(cx, y1, zc - 8, 9, 14)
	for s4: int in [-1, 1]:
		_bench(cx + s4 * 32 - 3, zc - 24, cx + s4 * 32 + 1, zc + 8, y1)
	uses.append_array([["high seat", [[cx, zc - 14]]], ["benches", [[cx + 18, zc]]]])


## Any village: the common oven under its own small roof: a domed oven of clay, wood stacked under a lean-to, a trough table, loaves on boards.
func _common_oven() -> void:
	var z1 := d - 20
	box(6, -4, 8, w - 7, -1, z1, &"found")
	box(6, 0, 8, w - 7, 0, z1, &"cobble")
	for x: int in [8, w - 9]:
		for z: int in [10, z1 - 2]:
			post(x, 1, z, 40, 2, &"oak")
	_walls_back(6, 8, w - 7, 11, 38, &"drystone")
	_gable(6, 8, w - 7, z1, 38, 66, 6, &"thatch" if wealth < 2 else &"tile")
	for s: int in [6, w - 9]:                                                 # boarded gables
		for iz in range(8, z1 + 1):
			for y in range(38, _under(6, 8, w - 7, z1, 38, 66, 6, true, s, iz) + 1):
				box(s, y, iz, s + 2, y, iz, &"plank")
	var ox := cx + 22
	drum(ox, 26, 1, 12, 0.0, 16.0, &"cobble", true)
	round_roof(ox, 26, 16.0, 5, &"daub", func(q: float) -> float: return 12.0 + sqrt(maxf(256.0 - q * q, 0.0)))
	for iy in range(13, 22):
		for ix in range(ox - 6, ox + 7):
			if absi(ix - ox) * 2 + (iy - 13) < 17:
				for z2 in range(28, 46):
					gone(ix, iy, z2)
				put(ix, 13, 32, &"ember")
	box(ox - 5, 13, 27, ox + 5, 13, 33, &"ember")
	box(ox - 9, 11, 41, ox + 9, 12, 45, &"slab")
	box(ox - 3, 22, 20, ox + 3, 74, 26, &"brick")
	_table(12, 20, 20, 48, 1, false)
	for k in 5:
		drum(16, 23 + k * 6, 13, 14, 0.0, 2.6, &"ochre")
	for r in 4:                                                              # split wood
		for c in 7:
			box(26 + c * 4, 1 + r * 4, 13, 28 + c * 4, 4 + r * 4, 20, &"freshoak" if (r + c) % 3 != 0 else &"bark")
	_bench(cx - 24, z1 - 6, cx - 8, z1 - 3)
	rod(Vector3(cx - 2, 1, 18), Vector3(cx - 2, 36, 13), 0.7, &"oak")                  # the peel, against the wall
	box(cx - 4, 34, 12, cx, 41, 13, &"plank")
	door = [cx, 1, z1, 34, 34]
	uses.append_array([["oven", [[ox, 56]]], ["table", [[30, 40]]]])


func _walls_back(x0: int, z0: int, x1: int, z1: int, hh: int, g: StringName) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			for y in range(1, hh + 1):
				stone(ix, y, iz, g, ix, 5, 9)


## Any village: the wash house: a long basin with sloped stones on three sides, a roof on posts open in its middle to the rain, linen on the line.
func _wash_house() -> void:
	var x0 := 8
	var x1 := w - 9
	var z0 := 8
	var z1 := d - 14
	box(x0, -4, z0, x1, -1, z1, &"found")
	box(x0, 0, z0, x1, 0, z1, &"slab")
	for x in range(x0 + 3, x1, (x1 - x0 - 6) / 4):
		for z: int in [z0 + 3, z1 - 3]:
			if z > cz and absi(x - cx) < 16:
				continue
			post(x, 1, z, 38, 2, &"oak")
	for iz in range(z0 - 4, z1 + 5):
		for ix in range(x0 - 4, x1 + 5):
			var e := mini(mini(ix - x0 + 4, x1 + 4 - ix), mini(iz - z0 + 4, z1 + 4 - iz))
			if e > 34 or ix < 0 or iz < 0 or ix >= w or iz >= d:
				continue
			for t in 3:
				shade(ix, 36 + e / 2 - t, iz, &"tile" if wealth > 1 else &"shingle", (e / 4) % 3)
	for ix2 in range(x0 + 2, x1 - 1):
		for z2: int in [z0 + 3, z1 - 3]:
			box(ix2, 35, z2 - 1, ix2, 37, z2 + 1, &"oak")
	# the basin toward the back, its washing stones, the spout
	box(cx - 44, 1, z0 + 12, cx + 44, 9, z0 + 38, &"ashlar")
	box(cx - 39, 6, z0 + 16, cx + 39, 9, z0 + 34, &"tunic")
	for ix3 in range(cx - 44, cx + 45):
		for k in 4:
			if posmod(ix3, 12) > 1:
				put(ix3, 9 - k / 2, z0 + 36 - 3 + k, &"slab")
	box(cx - 5, 1, z0 + 4, cx + 5, 22, z0 + 11, &"ashlar")
	box(cx - 1, 16, z0 + 12, cx + 1, 17, z0 + 15, IRON)
	box(cx, 9, z0 + 16, cx, 16, z0 + 16, &"bluewash")
	for l: int in [x0 + 9, x1 - 9]:                                             # linen on the lines at both ends
		box(l, 30, z0 + 3, l, 30, z1 - 3, &"rope")
		for lz: int in [z0 + 3, z1 - 3]:
			post(l, 1, lz, 36, 1, &"oak")
		for c in 3:
			box(l, 18 + c % 2 * 3, z0 + 40 + c * 11, l, 29, z0 + 48 + c * 11, [&"linen", &"tunic", &"whitewash"][c])
	for b in 2:                                                                # baskets
		drum(cx - 30 + b * 58, z1 - 14, 1, 6, 0.0, 4.6, &"ligger")
		drum(cx - 30 + b * 58, z1 - 14, 7, 8, 0.0, 3.8, &"linen")
	door = [cx, 1, z1, 24, 34]
	uses.append_array([["basin", [[cx, z0 + 48]]], ["line", [[x0 + 24, z0 + 58]]]])


# ------------------------------------------------------------------ what a quarter is known by from its way in (CultureForms.THING_SIZES)

## Boards on piles out over the water, land at the front: a head across the end, a boat made fast, pots, a net on its poles, a lamp.
func _jetty() -> void:
	var y := 7
	var z1 := d - 6
	for z in range(12, z1, 24):
		for x: int in [cx - 14, cx + 14]:
			post(x, -10, z, y + (9 if posmod(z, 48) == 12 else -1), 2, &"goak")
		box(cx - 15, y - 2, z - 1, cx + 15, y - 1, z + 1, &"goak")
	for iz in range(6, z1 + 1):
		for ix in range(cx - 14, cx + 15):
			shade(ix, y, iz, &"goak" if posmod(iz, 5) == 4 else &"plank", posmod(iz / 5, 3))
			if absi(ix - cx) in [9, 10]:
				put(ix, y - 1, iz, &"goak")
	for iz2 in range(6, 31):                                                # the head
		for ix2 in range(cx - 44, cx + 45):
			if absi(ix2 - cx) > 14:
				shade(ix2, y, iz2, &"plank", posmod(ix2 / 5, 3))
				put(ix2, y - 1, iz2, &"goak")
	for x2: int in [cx - 42, cx + 42]:
		for z2: int in [8, 28]:
			post(x2, -10, z2, y + 7, 2, &"goak")
	var bx := cx + 34                                                       # the boat, its rope to the nearest pile
	for iz3 in range(44, 109):
		var u := absf(float(iz3 - 76)) / 32.5
		var hw := 11.0 * (1.0 - u * u)
		var rise := -3.0 + 9.0 * u * u * u
		for ix3 in range(int(-hw) - 1, int(hw) + 2):
			var bottom := int(rise + 4.0 * absf(float(ix3)) / 11.0)
			for yy in range(bottom, bottom + (9 if absf(float(ix3)) > hw - 1.5 else 2)):
				put(bx + ix3, yy, iz3, &"rpaint" if yy == bottom + 8 else &"oak")
	for t: int in [66, 86]:
		box(bx - 9, 4, t, bx + 9, 5, t + 3, &"plank")
	rod(Vector3(bx - 6, 5, 58), Vector3(bx + 2, 7, 100), 0.7, &"wood")
	rod(Vector3(cx + 14, y + 4, 60), Vector3(bx - 4, 6, 52), 0.5, &"rope")
	rod(Vector3(cx + 14, y + 4, 84), Vector3(bx - 10, 7, 80), 0.5, &"rope")
	for px: int in [cx - 40, cx - 22]:                                         # a net hung to dry
		post(px, y + 1, 12, y + 30, 1, &"goak")
	for nx in range(cx - 40, cx - 21):
		for ny in range(y + 9 + posmod(nx, 3), y + 29):
			if posmod(nx + ny, 3) == 0 or posmod(nx - ny, 3) == 0 or ny > y + 26:
				put(nx, ny, 12, &"ligger")
	for k in 3:                                                              # pots
		drum(cx + 26 + k * 7, 12, y + 1, y + 5, 1.4, 3.4, &"ligger")
	post(cx - 13, y + 1, 32, y + 34, 1, &"oak")
	box(cx - 13, y + 33, 32, cx - 10, y + 33, 32, IRON)
	box(cx - 11, y + 28, 31, cx - 9, y + 32, 33, &"lamp")
	_barrel(cx + 38, y + 1, 23)
	door = [cx, y + 1, z1, 22, 34]


## What a mine throws out: a hill of broken rock with a barrow road up it, and beside it the hoist over the shaft's mouth.
func _spoil_heap() -> void:
	for iz in range(2, d - 26):
		for ix in range(2, w - 2):
			var q := Vector2(float(ix - 62) / 60.0, float(iz - 58) / 56.0).length()
			if q >= 1.0:
				continue
			var top := int(54.0 * pow(1.0 - q, 0.8) + (VoxelVolume.fbm(float(ix) * 0.09, float(iz) * 0.09, sd, 3) - 0.5) * 12.0 * (1.0 - q))
			for y in range(-3, top + 1):
				if y > top - 4:
					shade(ix, y, iz, [&"rubble", &"flint", &"stone"][int(VoxelVolume.hash3(ix / 4, y / 4, iz / 4) * 2.99)], int(VoxelVolume.hash3(ix / 3, y / 3, iz / 3) * 2.99))
				else:
					put(ix, y, iz, &"rubble")
	var tip := Vector3(62, 48, 58)                                              # planks for the barrow, from the front up to the crown
	var foot := Vector3(62, 1, d - 22)
	for k in 90:
		var p := foot.lerp(tip, float(k) / 89.0)
		clear(int(p.x) - 5, int(p.y) + 1, int(p.z), int(p.x) + 5, int(p.y) + 26, int(p.z) + 1)
		box(int(p.x) - 5, maxi(int(p.y) - 5, 0), int(p.z), int(p.x) + 5, int(p.y), int(p.z) + 1, &"plank" if posmod(k, 9) > 0 else &"oak")
	var hx := w - 42                                                          # the hoist: four legs, a wheel, a kibble on its rope
	var hz := 70
	for a: int in [-1, 1]:
		for b: int in [-1, 1]:
			rod(Vector3(hx + a * 22, -4, hz + b * 20), Vector3(hx + a * 5, 84, hz + b * 4), 2.0, &"oak")
	for ly: int in [26, 54]:
		var e := lerpf(22.0, 5.0, float(ly + 4) / 88.0)
		for b2: int in [-1, 1]:
			var ez := lerpf(20.0, 4.0, float(ly + 4) / 88.0)
			rod(Vector3(hx - e, ly, hz + b2 * ez), Vector3(hx + e, ly, hz + b2 * ez), 1.2, &"oak")
	box(hx - 7, 84, hz - 6, hx + 7, 87, hz + 6, &"oak")
	for wy in range(-9, 10):
		for wz in range(-9, 10):
			var r := wy * wy + wz * wz
			if r <= 85 and (r > 56 or wy == 0 or wz == 0):
				put(hx, 78 + wy, hz + wz, &"oak")
	box(hx - 14, 0, hz - 12, hx + 14, 4, hz + 12, &"logwall")                    # the shaft's collar, dark within
	box(hx - 10, 0, hz - 8, hx + 10, 4, hz + 8, &"dark")
	clear(hx - 10, 2, hz - 8, hx + 10, 4, hz + 8)
	box(hx, 24, hz + 9, hx, 78, hz + 9, &"rope")
	drum(hx, hz + 9, 14, 23, 0.0, 5.0, &"oak")
	drum(hx, hz + 9, 23, 24, 0.0, 4.0, &"rubble")
	drum(hx - 30, hz + 42, 2, 12, 0.0, 5.0, &"oak")                               # the windlass that turns it
	for s: int in [-1, 1]:
		post(hx - 30 + s * 9, -4, hz + 42, 16, 1, &"oak")
	box(hx - 39, 11, hz + 42, hx - 21, 12, hz + 42, &"oak")
	rod(Vector3(hx - 30, 12, hz + 42), Vector3(hx, 86, hz + 6), 0.5, &"rope")
	_cart(w - 52, d - 14, 0)
	door = [62, 1, d - 6, 24, 34]
	_yard(48, d - 24, 76, d - 6)


## Salt: shallow pans between clay banks, white heaps along them, and at the back the shed where the last of the brine is boiled off.
func _salt_pans() -> void:
	_yard(4, 4, w - 5, d - 5, &"daub")
	for row in 2:                                                             # four pans, a way a barrow goes between them
		for s: int in [-1, 1]:
			var x0: int = cx - 72 if s < 0 else cx + 16
			var z0 := 82 + row * 46
			box(x0, 0, z0, x0 + 56, 3, z0 + 38, &"daub")
			box(x0 + 3, 1, z0 + 3, x0 + 53, 2, z0 + 35, &"whitewash")
			clear(x0 + 3, 3, z0 + 3, x0 + 53, 3, z0 + 35)
			for iz in range(z0 + 3, z0 + 36):
				for ix in range(x0 + 3, x0 + 54):
					var e := mini(mini(ix - x0 - 3, x0 + 53 - ix), mini(iz - z0 - 3, z0 + 35 - iz))
					put(ix, 2, iz, &"whitewash" if e < 2 + int(VoxelVolume.hash3(ix / 4, row, iz / 4) * 5.0) else (&"bluewash" if row == 1 else &"tunic"))
			for k in 2:                                                        # what was raked up
				var hx: int = x0 + 16 + k * 24
				round_roof(hx, z0 + 19, 8.0, 9, &"whitewash", func(q: float) -> float: return 12.0 - q * 1.2)
	rod(Vector3(cx - 24, 4, 100), Vector3(cx - 44, 5, 118), 0.7, &"oak")             # a rake left on the bank
	box(cx - 46, 4, 114, cx - 42, 5, 122, &"oak")
	# the boiling shed: open at the front, a lead pan over a trench of fire, steam's louvre in the ridge
	for x: int in [cx - 60, cx - 30, cx + 30, cx + 60]:
		for z: int in [12, 62]:
			post(x, -4, z, 36, 2, &"oak")
	_walls_back(cx - 62, 10, cx + 62, 13, 36, &"daub")
	_gable(cx - 62, 10, cx + 62, 64, 36, 66, 6, &"reedthatch")
	for gx: int in [cx - 62, cx + 60]:
		for gz in range(10, 65):
			for gy in range(36, _under(cx - 62, 10, cx + 62, 64, 36, 66, 6, true, gx, gz) + 1):
				box(gx, gy, gz, gx + 2, gy, gz, &"plank")
	smoke = Vector3i(cx - 25, 68, 37)
	box(cx - 46, 1, 22, cx - 4, 9, 44, &"brick")
	box(cx - 42, 1, 40, cx - 8, 6, 45, &"ember")
	box(cx - 47, 10, 21, cx - 3, 13, 45, &"lead")
	box(cx - 45, 12, 23, cx - 5, 13, 43, &"whitewash")
	for b in 3:                                                               # baskets that drip, on their shelf
		drum(cx + 20 + b * 13, 20, 12, 20, 0.0, 4.6, &"ligger")
		drum(cx + 20 + b * 13, 20, 21, 23, 0.0, 3.4, &"whitewash")
	box(cx + 12, 10, 14, cx + 54, 11, 26, &"plank")
	for px: int in [cx + 13, cx + 53]:
		box(px, 1, 15, px + 1, 9, 25, &"oak")
	for c in 6:                                                               # wood for the fire
		box(cx + 40 + (c % 3) * 5, 1 + (c / 3) * 4, 44, cx + 43 + (c % 3) * 5, 4 + (c / 3) * 4, 58, &"bark" if c % 2 == 0 else &"freshoak")
	door = [cx, 1, d - 6, 26, 34]


## Tanners: a lane between two rows of frames, a hide laced in each, a beam to scrape on, and the pits at its end.
func _hide_frames() -> void:
	_yard(4, 4, w - 5, d - 5, &"dirt")
	var n := 0
	for s: int in [-1, 1]:
		for k in 5:
			var x: int = cx + s * 30
			var z := 44 + k * 26
			for zz: int in [z - 10, z + 10]:
				post(x, -4, zz, 38, 1, &"oak")
				rod(Vector3(x + s * 12, 0, zz), Vector3(x, 28, zz), 0.8, &"oak")
			box(x - 1, 37, z - 11, x + 1, 38, z + 11, &"oak")
			box(x - 1, 7, z - 11, x + 1, 8, z + 11, &"oak")
			var g: StringName = [&"belt", &"linen", &"trous", &"bark", &"daub"][posmod(n * 2 + sd, 5)]
			for y in range(10, 36):                                          # the hide: legs at its corners, narrower in the flank
				var v := absf(float(y - 23)) / 13.0
				var hw := int(5.5 + 3.0 * v * v)
				for dz in range(-hw, hw + 1):
					if v > 0.75 and absi(dz) < 3:
						continue
					put(x, y, z + dz, g)
			for y2: int in [11, 17, 29, 35]:                                    # the lacing
				for t: int in [-1, 1]:
					for q in range(5, 10):
						if not filled(x, y2, z + t * q):
							put(x, y2, z + t * q, &"rope")
			n += 1
	for p in 3:                                                                # the pits, each darker than the last
		var px: int = cx - 42 + p * 42
		drum(px, 18, -4, 3, 0.0, 12.0, &"found")
		drum(px, 18, 1, 3, 0.0, 9.0, [&"daub", &"trous", &"belt"][p])
		clear(px - 5, 3, 13, px + 5, 3, 23)
	rod(Vector3(cx - 12, 1, 38), Vector3(cx + 6, 15, 34), 3.0, &"wood")             # the scraping beam on its trestle
	box(cx + 4, 1, 32, cx + 6, 12, 36, &"oak")
	box(cx + 14, 1, 30, cx + 28, 7, 40, &"linen")
	door = [cx, 1, d - 6, 26, 34]


## The way into a people's own quarter. Every one lets a loaded cart through: 2.7 m high, two and a half wide.
const GATE_HALF := 20
const GATE_HIGH := 43


## Hearthfolk: a roofed gate of oak with a bench on either hand, roses up its posts.
func _gate_hearth() -> void:
	for s: int in [-1, 1]:
		for z: int in [cz - 14, cz + 14]:
			post(cx + s * 27, -8, z, 58, 2, &"oak")
			rod(Vector3(cx + s * 27, 40, z), Vector3(cx + s * 15, 55, z), 1.2, &"oak")
		box(cx + s * 27 - 4, 7, cz - 13, cx + s * 27 + 4, 8, cz + 13, &"plank")
		box(cx + s * 27 - 5, -4, cz - 17, cx + s * 27 + 5, 3, cz + 17, &"found")
		for k in 60:
			var a := float(k) * 0.55
			put(cx + s * 27 + int(round(cos(a) * 3.0)), k, cz + 14 + int(round(sin(a) * 3.0)), &"leaf" if k % 5 != 0 else &"flower")
	for z2: int in [cz - 14, cz + 14]:
		box(cx - 30, 57, z2 - 2, cx + 30, 60, z2 + 2, &"oak")
	_gable(cx - 30, cz - 16, cx + 30, cz + 16, 58, 84, 5, &"thatch" if wealth < 2 else &"tile")
	for gx: int in [cx - 29, cx + 29]:
		for gz in range(cz - 15, cz + 16):
			box(gx, 60, gz, gx, _under(cx - 30, cz - 16, cx + 30, cz + 16, 58, 84, 5, true, gx, gz), gz, &"plast")


## Clanfolk: two standing stones and a third across them, a spiral cut in each, rags tied to a thorn beside.
func _gate_clan() -> void:
	for s: int in [-1, 1]:
		for y in range(-10, 60):
			var r := 8.0 - float(maxi(y, 0)) * 0.03 + VoxelVolume.fbm(float(y) * 0.08, float(s), sd, 2) * 2.0
			for iz in range(-9, 10):
				for ix in range(-9, 10):
					if absf(float(ix)) * 1.1 <= r - 1.0 and absf(float(iz)) <= r and absi(ix) + absi(iz) < r * 1.7:
						shade(cx + s * 32 + ix, y, cz + iz, &"drystone", int(VoxelVolume.hash3(ix / 3, y / 4, iz / 3) * 3.99))
		for k in 60:                                                     # the spiral on its street side
			var a := float(k) * 0.32
			var q := float(k) * 0.1
			var px: int = cx + s * 32 + int(round(cos(a) * q))
			var py := 34 + int(round(sin(a) * q))
			for z in range(cz + 12, cz, -1):
				if filled(px, py, z):
					put(px, py, z, &"ochre")
					break
	for ix2 in range(cx - 43, cx + 44):
		for iz2 in range(cz - 8, cz + 9):
			var sag := int(2.0 * VoxelVolume.fbm(float(ix2) * 0.07, float(iz2) * 0.07, sd + 1, 2))
			for y2 in range(56, 68 + sag):
				if absi(ix2 - cx) < 43 - absi(y2 - 62) / 2:
					shade(ix2, y2, iz2, &"drystone" if y2 < 66 + sag else &"moss", int(VoxelVolume.hash3(ix2 / 5, y2 / 4, iz2 / 5) * 2.99))


## Fjordfolk: two ship's stems leaning to each other, beasts at their heads, shields along the rail between.
func _gate_fjord() -> void:
	for s: int in [-1, 1]:
		for k in 80:
			var t := float(k) / 79.0
			var x := cx + s * (30.0 + 10.0 * sin(t * PI * 0.9) - 8.0 * t)
			box(int(x) - 2, int(t * 76.0) - 6, cz - 3, int(x) + 2, int(t * 76.0) - 5, cz + 3, &"rpaint" if k % 12 < 2 else &"oak")
		_beast(cx + s * 27, 74, cz, s)
		post(cx + s * 27, 60, cz, 76, 2, &"oak")
	box(cx - 34, 56, cz - 2, cx + 34, 60, cz + 2, &"oak")
	for k2 in 5:
		_shield(cx - 24 + k2 * 12, 58, cz + 3, k2)
		_shield(cx - 24 + k2 * 12, 58, cz - 3, k2 + 1)


## Imperial: a marble arch of one bay, a garland in the frieze, an attic for the people's name.
func _gate_imperial() -> void:
	for iz in range(cz - 12, cz + 13):
		for ix in range(cx - 44, cx + 45):
			var a := absi(ix - cx)
			var q := float(ix - cx) / 24.0
			for y in range(-8, 88):
				var open := a < 24 and y < 38 + int(sqrt(maxf(1.0 - q * q, 0.0)) * 22.0) and y >= 0
				if open or (y > 76 and absi(iz - cz) > 9):
					continue
				if y < 0 and a < 24:
					continue
				put(ix, y, iz, &"ashlar" if y < 6 or y in [62, 63, 75, 76, 86, 87] else (&"ochre" if y in [68, 69] and posmod(ix, 6) < 4 and absi(iz - cz) == 12 else &"whitewash"))
	for s: int in [-1, 1]:
		for z: int in [cz + 15, cz - 15]:
			_column(cx + s * 34, z, 0, 60, 3)
			box(cx + s * 34 - 5, 60, mini(z, cz), cx + s * 34 + 5, 63, maxi(z, cz), &"ashlar")


## Wellfolk: a pointed arch in tiles between two slim towers with blue caps, lamps on chains.
func _gate_well() -> void:
	var g := _mud_wall()
	for iz in range(cz - 9, cz + 10):
		for ix in range(cx - 38, cx + 39):
			var a := absi(ix - cx)
			for y in range(0 if a < 23 else -6, 76):
				if y < 66 - int(pow(float(a) / 23.0, 2.0) * 22.0) and a < 23:
					continue
				var face := absi(iz - cz) == 9
				put(ix, y, iz, (&"bluewash" if posmod(ix + y, 8) < 4 else &"tunic") if face and a < 30 and y > 6 else g)
	for s: int in [-1, 1]:
		drum(cx + s * 42, cz, -6, 88, 0.0, 8.0, g)
		for y2: int in [30, 58, 84]:
			drum(cx + s * 42, cz, y2, y2 + 2, 0.0, 9.0, &"bluewash")
		_dome(cx + s * 42, cz, 88, 8.0, &"tunic", 7.0)
		for z: int in [cz + 12, cz - 12]:
			box(cx + s * 30, 46, mini(z, cz), cx + s * 30, 47, maxi(z, cz), IRON)
			box(cx + s * 30 - 1, 40, z - 1, cx + s * 30 + 1, 45, z + 1, &"lamp")


## Fenfolk: bundles of reed as thick as a man, bent together overhead and bound, eel traps and a lantern hung in the crown.
func _gate_fen() -> void:
	for z: int in [cz - 8, cz + 8]:
		for k in 120:
			var a := PI * float(k) / 119.0
			var p := Vector3(cx + cos(a) * 37.0, sin(a) * 66.0 - 2.0, z)
			var r := 4.6 - 2.0 * sin(a)
			for iy in range(-4, 5):
				for ix in range(-4, 5):
					for iz in range(-4, 5):
						if ix * ix + iy * iy + iz * iz <= r * r:
							shade(int(p.x) + ix, int(p.y) + iy, z + iz, &"straw" if posmod(k, 14) < 2 else &"reedthatch", posmod(ix + iz, 4))
	for b in 7:
		var a2 := PI * float(b + 1) / 8.0
		rod(Vector3(cx + cos(a2) * 37.0, sin(a2) * 66.0 - 2.0, cz - 8), Vector3(cx + cos(a2) * 37.0, sin(a2) * 66.0 - 2.0, cz + 8), 1.0, &"goak")
	box(cx, 56, cz, cx, 64, cz, &"rope")
	box(cx - 2, 52, cz - 2, cx + 2, 56, cz + 2, &"lamp")
	for s: int in [-1, 1]:
		drum(cx + s * 37, cz, 0, 4, 0.0, 6.0, &"goak")
		drum(cx + s * 37, cz, 5, 16, 1.6, 4.0, &"ligger")


## Steppe riders: two tall poles leaning out, horse tails at their heads, a rope of flags from one to the other.
func _gate_steppe() -> void:
	for s: int in [-1, 1]:
		rod(Vector3(cx + s * 31, -8, cz), Vector3(cx + s * 38, 96, cz), 2.0, &"rpaint")
		drum(cx + s * 38, cz, 95, 99, 0.0, 3.4, &"ochre")
		for t in 5:
			var a := float(t) * TAU / 5.0
			rod(Vector3(cx + s * 38, 93, cz), Vector3(cx + s * 38 + cos(a) * 6.0, 72, cz + sin(a) * 6.0), 1.0, &"hair")
		drum(cx + s * 31, cz, -4, 5, 0.0, 9.0, &"cobble")
	var last := Vector3(cx - 37, 88, cz)
	for k in 13:
		var u := float(k) / 12.0
		var p := Vector3(lerpf(cx - 37, cx + 37, u), 88.0 - 14.0 * sin(u * PI), cz)
		rod(last, p, 0.6, &"rope")
		if k > 0 and k < 12:
			box(int(p.x) - 2, int(p.y) - 11, cz, int(p.x) + 2, int(p.y), cz, [&"rpaint", &"ochre", &"tunic", &"linen"][k % 4])
		last = p


## Canopy kin: carved posts under a small roof swept up at both ends, masks looking both ways.
func _gate_canopy() -> void:
	for s: int in [-1, 1]:
		post(cx + s * 29, -8, cz, 66, 4, &"trunk")
		for yb in range(6, 60, 9):
			box(cx + s * 29 - 4, yb, cz - 4, cx + s * 29 + 4, yb + 1, cz + 4, &"rpaint" if yb % 2 == 0 else &"ochre")
		for z: int in [-1, 1]:
			var fz: int = cz + z * 5
			box(cx + s * 29 - 5, 34, fz, cx + s * 29 + 5, 48, fz, &"ochre")
			box(cx + s * 29 - 5, 49, fz, cx + s * 29 + 5, 51, fz, &"rpaint")
			for e: int in [-3, 2]:
				box(cx + s * 29 + e, 43, fz, cx + s * 29 + e + 1, 44, fz, &"dark")
			box(cx + s * 29 - 3, 37, fz, cx + s * 29 + 3, 38, fz, &"dark")
	box(cx - 44, 66, cz - 3, cx + 44, 70, cz + 3, &"rpaint")
	for ix in range(2, w - 2):
		var u := float(ix - cx) / float(cx - 2)
		var ridge := 80.0 + 16.0 * u * u
		for iz in range(cz - 17, cz + 18):
			var top := lerpf(ridge, 66.0 + 12.0 * u * u, absf(float(iz - cz)) / 17.0)
			for y in range(int(top) - 3, int(top) + 1):
				shade(ix, y, iz, &"reedthatch", (y / 4) % 4)
	for s2: int in [-1, 1]:
		box(cx + s2 * 29 - 2, 69, cz - 2, cx + s2 * 29 + 2, 80, cz + 2, &"trunk")


## Hedgefolk: a hedge clipped to a round, a low bank on both hands, flowers in it and a painted board that swings.
func _gate_hedge() -> void:
	for iz in range(cz - 10, cz + 11):
		for ix in range(cx - 46, cx + 47):
			for y in range(-2, 76):
				var v := Vector2(float(ix - cx), float(y - 26))
				var out := v.length() + VoxelVolume.fbm(float(ix) * 0.1 + float(y) * 0.1, float(iz) * 0.12, sd, 2) * 4.0
				var bank := y < 26 and absi(ix - cx) < 46 and absi(ix - cx) >= 24
				if (out < 47.0 or bank) and v.length() > 31.0 and not (absi(ix - cx) < 24 and y < 26) and absi(iz - cz) <= 10 - int(VoxelVolume.hash3(ix / 2, y / 2, 3) * 3.0):
					put(ix, y, iz, &"leaf" if VoxelVolume.hash3(ix, y, iz) < 0.965 else &"flower")
	for s: int in [-1, 1]:
		for k in 3:
			rod(Vector3(cx + s * (34 + k * 4), -6, cz - 4 + k * 4), Vector3(cx + s * (36 + k * 2), 40, cz), 1.6, &"trunk")


## Forgefolk: two squared pylons that lean, a lintel cut with hammers, fire bowls at their feet.
func _gate_forge() -> void:
	for s: int in [-1, 1]:
		for y in range(-8, 64):
			var inn := 23 + maxi(y, 0) / 40
			var outw := 46 - maxi(y, 0) / 7
			for iz in range(cz - 12 + maxi(y, 0) / 12, cz + 13 - maxi(y, 0) / 12):
				for a in range(inn, outw + 1):
					stone(cx + s * a, y, iz, &"basalt" if y % 21 < 3 else &"ashlar", a + iz, 9, 16)
		for z: int in [cz + 18, cz - 18]:
			drum(cx + s * 34, z, 0, 9, 0.0, 2.6, &"basalt")
			drum(cx + s * 34, z, 10, 13, 0.0, 5.0, IRON)
			drum(cx + s * 34, z, 13, 15, 0.0, 3.4, &"ember")
	box(cx - 44, 64, cz - 8, cx + 44, 76, cz + 8, &"basalt")
	for z2: int in [cz - 9, cz + 9]:
		for k: int in [-26, 0, 26]:
			box(cx + k - 1, 66, z2, cx + k + 1, 71, z2, &"ochre")
			box(cx + k - 4, 72, z2, cx + k + 4, 74, z2, &"ochre")
