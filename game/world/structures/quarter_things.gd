class_name QuarterThings
extends CultureHalls
## The working things of a quarter, second lot (docs/cloud/dg/THINGS.md; CT's `wants` in lands/quarters.json): what one sees from the road and
## knows the place by, and what somebody works at.
##   saw yard       saw_pit, board_shed               landing     ferry_stage, smokehouse
##   farmyard       goose_house, midden               fold        shearing_floor, dye_vats (the works have them too)
##   forges         slag_heap, shoeing_frame          mill        sack_hoist
##   posting yard   road_bar, shoeing_frame           orchard     fruit_press
##   market         weigh_house                       great pens  great_pens
##   a town's quay  harbour_crane, net_loft
## Same strokes and contract as CultureHalls (CultureForms.THING_SIZES, grow()): front to +Z, no ground of their own but floors that are
## for something: the land's own cover goes on beneath them.
## meta.works: [[what, x, y, z, look x, look z], ..] where whoever works there stands, and what he looks at (voxels; places() in metres).
## meta.keeps: [[species, x, z, radius], ..] where beasts are kept in it.
## ctx.foot: so many voxels (0 to 40) all of it goes further down into falling ground.
## By its seed: which hand it lies to, how much lies about, what is roofed.

var side := 1                          # which hand it lies to


func _begin() -> void:
	side = 1 if rnd(1) < 0.5 else -1


## All x of these strokes are counted from the middle, toward the hand it lies to.
func at(a: int) -> int:
	return cx + side * a


func bx(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName) -> void:
	box(mini(at(x0), at(x1)), y0, z0, maxi(at(x0), at(x1)), y1, z1, g)


## A post that goes into the ground.
func pole(x: int, z: int, y1: int, r: int, g: StringName = &"oak") -> void:
	post(at(x), -Y0, z, y1, r, g)


func bar(a: Vector3, b: Vector3, r: float, g: StringName = &"oak") -> void:
	rod(Vector3(cx + side * a.x, a.y, a.z), Vector3(cx + side * b.x, b.y, b.z), r, g)


func tub(x: int, z: int, y0: int, y1: int, r0: float, r1: float, g: StringName) -> void:
	drum(at(x), z, y0, y1, r0, r1, g)


func works_at(what: String, x: int, z: int, lx: int, lz: int, y := 0) -> void:
	works.append([what, at(x), y, z, at(lx), lz])


## A lantern on an iron arm, from a post at (x, z) toward `to` voxels aside.
func lamp(x: int, z: int, y: int, to := 4) -> void:
	bx(x, y + 5, z, x + to, y + 5, z, IRON)
	bx(x + to - 1, y + 4, z - 1, x + to + 1, y + 4, z + 1, IRON)
	bx(x + to - 1, y + 1, z - 1, x + to + 1, y + 3, z + 1, &"lamp")
	bx(x + to - 1, y, z - 1, x + to + 1, y, z + 1, IRON)


## A trunk along x, its cut ends pale.
func trunk(x0: int, x1: int, y: int, z: int, r: float) -> void:
	for x in range(x0, x1 + 1):
		for a in range(-int(r) - 1, int(r) + 2):
			for b in range(-int(r) - 1, int(r) + 2):
				var q := sqrt(float(a * a + b * b))
				if q <= r + 0.3:
					put(at(x), y + a, z + b, &"bark" if q > r - 1.0 else &"freshoak")


## A wattle hurdle between two points along one axis.
func hurdle(x0: int, z0: int, x1: int, z1: int, hh: int) -> void:
	var n := maxi(absi(x1 - x0), absi(z1 - z0))
	for i in n + 1:
		var x := x0 + signi(x1 - x0) * i
		var z := z0 + signi(z1 - z0) * i
		if posmod(i, 10) == 0 or i == n:
			pole(x, z, hh + 1, 1)
			continue
		for y in range(0, hh):
			var out := 1 if posmod(i / 10 + y / 2, 2) == 0 else 0
			put(at(x) + (out if x0 == x1 else 0), y, z + (out if x0 != x1 else 0), &"wood" if posmod(y / 2, 3) != 0 else &"goak")


## Rails between posts, `n` of them.
func rails(x0: int, z0: int, x1: int, z1: int, hh: int, n := 3) -> void:
	var l := maxi(absi(x1 - x0), absi(z1 - z0))
	var m := maxi(1, roundi(float(l) / 26.0))
	for k in m + 1:
		var t := float(k) / float(m)
		pole(roundi(lerpf(x0, x1, t)), roundi(lerpf(z0, z1, t)), hh, 1)
	for r in n:
		var y := hh - 2 - r * ((hh - 4) / n)
		bx(x0, y, z0, x1, y + 1, z1, &"oak")


## A shed's roof sloping along z from `ya` at za to `yb` at zb, three thick.
func slope(x0: int, x1: int, za: int, zb: int, ya: int, yb: int, g: StringName) -> void:
	for z in range(za, zb + 1):
		var y := roundi(lerpf(ya, yb, float(z - za) / float(zb - za)))
		var y2 := roundi(lerpf(ya, yb, float(mini(z + 1, zb) - za) / float(zb - za)))
		for x in range(x0, x1 + 1):
			for yy in range(mini(y, y2) - 2, y + 1):
				shade(at(x), yy, z, g, (z / 5) % 3 + int(VoxelVolume.hash3(x, yy, z) * 1.6))


func roof_g() -> StringName:
	return [&"thatch", &"shingle", &"shingle", &"tile"][wealth]


## Four posts with a gabled roof over them, the ridge along x.
func canopy(x0: int, z0: int, x1: int, z1: int, eave: int, ridge: int) -> void:
	for x: int in [x0, x1]:
		for z: int in [z0, z1]:
			pole(x, z, eave + 1, 2)
		bx(x, eave, z0, x, eave + 2, z1, &"oak")
		pole(x, (z0 + z1) / 2, 0, 0)
		bx(x, eave, (z0 + z1) / 2, x, ridge - 2, (z0 + z1) / 2, &"oak")
	for z2: int in [z0, z1]:
		bx(x0, eave, z2, x1, eave + 2, z2, &"oak")
	_gable(mini(at(x0), at(x1)), z0, maxi(at(x0), at(x1)), z1, eave, ridge, 5, roof_g())


func heap(x: int, z: int, r: float, hh: float, gs: Array[StringName], rough := 0.4) -> void:
	for iz in range(z - int(r) - 1, z + int(r) + 2):
		for ix in range(at(x) - int(r) - 1, at(x) + int(r) + 2):
			var q := Vector2(ix - at(x), iz - z).length() / r
			var n := (VoxelVolume.fbm(float(ix) * 0.13, float(iz) * 0.13, sd, 3) - 0.5) * 2.0 * rough
			if q + n * 0.3 >= 1.0 or ix < 0 or iz < 0 or ix >= w or iz >= d:
				continue
			var top := int(hh * pow(clampf(1.0 - q, 0.0, 1.0), 0.75) * (1.0 + n * 0.5))
			for y in range(-3, top + 1):
				put(ix, y, iz, gs[int(VoxelVolume.hash3(ix / 3, y / 3, iz / 3) * (float(gs.size()) - 0.01))])


func basket(x: int, z: int, g: StringName, y := 0) -> void:
	tub(x, z, y, y + 5, 0.0, 4.6, &"rope")
	tub(x, z, y + 6, y + 6, 0.0, 3.8, g)
	tub(x, z, y + 7, y + 7, 0.0, 2.2, g)


# ------------------------------------------------------------------ the saw yard

## Two men's saw: the trunk lies on trestles a man high, one stands on it, one under it. A thing cannot open the ground, so the pit is over it.
func _saw_pit() -> void:
	_begin()
	var zc := 40
	var ln := 40 + int(rnd(2) * 8.0)
	for x: int in [-28, 28]:
		for z: int in [-1, 1]:
			bar(Vector3(x, -Y0, zc + z * 17), Vector3(x, 33, zc + z * 7), 1.8)
		bx(x - 2, 31, zc - 13, x + 2, 34, zc + 13, &"oak")
		bar(Vector3(x, 12, zc - 13), Vector3(x, 12, zc + 13), 1.0)
	bx(-28, 13, zc - 13, 28, 14, zc - 12, &"oak")
	trunk(-ln, ln, 41, zc, 6.0)
	for x2 in range(-ln, ln + 1):                                 # squared above, so that one stands on it
		for z2 in range(zc - 7, zc + 8):
			for y in range(45, 49):
				gone(at(x2), y, z2)
			if absi(z2 - zc) < 5:
				put(at(x2), 44, z2, &"freshoak")
	for x3 in range(3, ln + 1):                                   # the cut
		for y3 in range(34, 48):
			gone(at(x3), y3, zc)
	bx(1, 17, zc, 4, 68, zc, IRON)                               # the long saw, a tiller above, a box below
	bx(2, 67, zc - 5, 3, 68, zc + 5, &"oak")
	bx(2, 16, zc - 4, 3, 18, zc + 4, &"oak")
	heap(4, zc + 3, 14.0, 6.0, [&"freshoak", &"straw", &"freshoak"], 0.2)
	for r: int in [-1, 1]:                                         # the ladder to the trunk
		bar(Vector3(-ln - 9, 0, zc + 3 + r * 5), Vector3(-ln + 1, 45, zc + 3 + r * 5), 0.8)
	for k in 7:
		var t := (float(k) + 0.6) / 7.4
		bx(roundi(lerpf(-ln - 9, -ln + 1, t)), roundi(45.0 * t), zc - 2, roundi(lerpf(-ln - 9, -ln + 1, t)), roundi(45.0 * t), zc + 8, &"plank")
	for b in 5 + int(rnd(3) * 3.0):                                # boards it has cut, leaned on the far trestle
		bx(31 + b * 2, 0, zc - 9 + b % 2, 31 + b * 2, 28 - b, zc - 4 + b % 2, &"freshoak" if b % 2 == 0 else &"plank")
	var logs := 1 + int(rnd(4) * 2.99)                            # what waits
	for l in logs:
		trunk(-34 + l * 3, 30 - l * 5, 4 + (0 if l < 2 else 8), d - 12 - (l % 2) * 11 - (5 if l == 2 else 0), 4.6)
	if rnd(5) < 0.5:
		canopy(-46, 12, 46, 66, 78, 98)
		lamp(-46, 66, 40, 5)
	else:
		pole(-46, 62, 42, 1)
		lamp(-46, 62, 34, 5)
	works_at("saw_above", -8, zc, 2, zc, 45)
	works_at("saw_below", 14, zc + 11, 3, zc)
	door = [cx, 0, d - 1, 24, 34]


## Boards seasoning in the dry: a long lean-to of bays, a stack in each, the newest palest, one bay open for the next.
func _board_shed() -> void:
	_begin()
	var x0 := -58
	var x1 := 58
	for k in 4:
		var x := x0 + k * 38 + (1 if k == 3 else 0)
		pole(x, 10, 40, 1)
		pole(x, 52, 50, 2)
		bar(Vector3(x, 41, 10), Vector3(x, 51, 52), 1.2)
		bar(Vector3(x, 38, 52), Vector3(x, 47, 42), 0.8)
	bx(x0, 40, 10, x1, 42, 11, &"oak")
	bx(x0, 50, 51, x1, 52, 52, &"oak")
	slope(x0 - 4, x1 + 4, 4, 60, 44, 56, roof_g())
	for q in 13:                                                    # boarded at the back, with gaps for the wind
		bx(x0 + q * 9, 0, 9, x0 + q * 9 + 6, 40, 9, &"plank")
	var empty := int(rnd(2) * 2.99)
	var ages: Array[StringName] = [&"freshoak", &"plank", &"goak"]
	for b in 3:
		var xa := x0 + 4 + b * 38
		if b == empty:
			for bb in 3:
				bx(xa + 2, 0, 18 + bb * 12, xa + 28, 1, 20 + bb * 12, &"oak")
			continue
		var g := ages[posmod(b + int(rnd(3) * 3.0), 3)]
		var n := 4 + int(rnd(4 + b) * 6.0)
		for z: int in [16, 30, 44]:
			bx(xa, 0, z, xa + 30, 2, z + 2, &"oak")
		for c in n:
			for br in 4:
				bx(xa + (c + br) % 2, 3 + c * 3, 15 + br * 9, xa + 29 + (c * 3 + br) % 3, 4 + c * 3, 21 + br * 9, g)
			for st: int in [xa + 3, xa + 15, xa + 27]:
				if c < n - 1:
					bx(st, 5 + c * 3, 15, st + 1, 5 + c * 3, 48, &"oak")
	for p in 4:                                                    # beams on end against the last post
		bx(x1 + 2, 0, 20 + p * 5, x1 + 4, 34 + p * 2, 22 + p * 5, &"freshoak")
	lamp(-20, 53, 38, 4)
	bx(x0 - 1, 24, 53, x0 + 4, 34, 54, &"plank")                    # the tally by the first post
	for t in 4:
		bx(x0 + 1, 26 + t * 2, 55, x0 + 1 + t % 3, 26 + t * 2, 55, &"whitewash")
	works_at("stack", x0 + 20 + empty * 38, 60, x0 + 20 + empty * 38, 30)
	works_at("tally", x0 + 2, 66, x0 + 2, 54)
	door = [cx, 0, d - 1, 24, 34]


# ------------------------------------------------------------------ the farmyard

## Geese: their low house with its plank and its row of nests, a stone basin, a hurdle round it all with a gap for the goose girl.
func _goose_house() -> void:
	_begin()
	var x1 := 46
	var z0 := 6
	var z1 := d - 14
	hurdle(-x1, z0, x1, z0, 13)
	hurdle(-x1, z0, -x1, z1, 13)
	hurdle(x1, z0, x1, z1, 13)
	hurdle(-x1, z1, -11, z1, 13)
	hurdle(11, z1, x1, z1, 13)
	bar(Vector3(11, 2, z1 - 1), Vector3(24, 2, z1 - 14), 0.8, &"oak")             # the gate, open inward
	bar(Vector3(11, 11, z1 - 1), Vector3(24, 11, z1 - 14), 0.8, &"oak")
	for g in 5:
		bar(Vector3(12 + g * 3, 1, z1 - 2 - g * 3), Vector3(12 + g * 3, 13, z1 - 2 - g * 3), 0.6, &"ligger")
	var hx0 := -40
	var hx1 := 8 + int(rnd(2) * 8.0)
	var wall: StringName = [&"daub", &"plank", &"drystone", &"brick"][wealth]
	for z in range(z0 + 4, z0 + 31):
		for x in range(hx0, hx1 + 1):
			var edge := mini(mini(x - hx0, hx1 - x), mini(z - z0 - 4, z0 + 30 - z))
			if edge < 2:
				for y in range(-4, 17):
					put(at(x), y, z, &"oak" if edge < 2 and (posmod(x - hx0, 16) < 2 or y > 14) else wall)
			else:
				put(at(x), 0, z, &"straw")
	_gable(mini(at(hx0), at(hx1)), z0 + 4, maxi(at(hx0), at(hx1)), z0 + 30, 17, 31, 3, &"thatch" if wealth < 3 else &"tile")
	for ex: int in [hx0, hx1]:
		for z3 in range(z0 + 4, z0 + 31):
			for y3 in range(17, 31 - absi(z3 - z0 - 17)):
				put(at(ex), y3, z3, &"plank")
	var holes := 2 + int(rnd(3) * 2.0)
	for k in holes:                                                # their doors, each with its plank
		var x4 := hx0 + 9 + k * 14
		for z4 in range(z0 + 28, z0 + 31):
			for y4 in range(1, 11):
				for a in range(-3, 4):
					if y4 < 8 or absi(a) < 11 - y4:
						gone(at(x4 + a), y4, z4)
		bx(x4 - 3, 0, z0 + 31, x4 + 3, 0, z0 + 38, &"plank")
	var by := 62                                                    # the basin
	bx(12, -4, by - 12, 42, 5, by + 12, &"cobble")
	bx(15, 3, by - 9, 39, 5, by + 9, &"tunic")
	for a2 in range(15, 40):
		for b2 in range(by - 9, by + 10):
			gone(at(a2), 5, b2)
	bx(5, 0, by - 3, 11, 2, by + 3, &"cobble")                      # a stone to get in by
	bx(-38, 0, 62, -14, 4, 67, &"oak")                              # corn in a trough
	bx(-36, 4, 64, -16, 4, 65, &"hay")
	basket(34, z0 + 10, &"straw")
	pole(-12, z1, 30, 1)
	lamp(-12, z1, 24, -4)
	works_at("feed", -26, 74, -26, 65)
	works_at("eggs", hx1 + 8, z0 + 20, hx1, z0 + 20)
	keeps.append(["goose", at(-8), 56, 16])
	door = [cx, 0, z1, 20, 34]


## The midden: three low walls, the heap in them with straw and the fork that never leaves it, a plank up it, the barrow.
func _midden() -> void:
	_begin()
	var x1 := 42
	var z1 := 54
	for z in range(6, z1 + 1):
		for x in range(-x1, x1 + 1):
			if x1 - absi(x) >= 5 and z - 6 >= 5:
				continue
			var top := 13 - int(VoxelVolume.hash3(x / 7, 3, z / 7) * 3.0)
			for y in range(-6, top + 1):
				stone(at(x), y, z, &"drystone", x if z - 6 < 5 else z, 5, 11)
	var hh := 14.0 + rnd(2) * 9.0
	heap(int(rnd(3) * 10.0) - 5, 32, 31.0, hh, [&"soil", &"dirt", &"soil", &"straw", &"soil", &"dirt"], 0.5)
	for k in 40:                                                    # the plank the barrow goes up by
		var t := float(k) / 39.0
		var y2 := roundi(lerpf(0.0, hh * 0.66, t))
		bx(-4, maxi(y2 - 3, 0), 72 - k, 4, y2, 72 - k, &"plank")
		for a in range(-6, 7):
			for y3 in range(y2 + 1, y2 + 30):
				if t < 0.9:
					gone(at(a), y3, 72 - k)
	bar(Vector3(20, 4, 34), Vector3(24, 34, 36), 0.7, &"wood")         # the fork
	bx(17, 8, 34, 23, 8, 34, IRON)
	var bz := 68                                                    # the barrow
	bx(18, 6, bz - 5, 34, 7, bz + 5, &"plank")
	for s: int in [-5, 5]:
		bx(18, 8, bz + s, 34, 12, bz + s, &"plank")
		bar(Vector3(18, 7, bz + s), Vector3(4 + 6, 9, bz + s), 0.6, &"oak")
		bx(20, 0, bz + s, 21, 6, bz + s, &"oak")
	bx(34, 8, bz - 5, 34, 12, bz + 5, &"plank")
	for a2 in range(-5, 6):
		for b2 in range(-5, 6):
			if a2 * a2 + b2 * b2 <= 27:
				put(at(38 + a2), 5 + b2, bz, &"oak")
	bx(33, 5, bz - 1, 38, 6, bz + 1, &"oak")
	bx(20, 8, bz - 4, 33, 11, bz + 4, &"soil")
	works_at("fork", -14, 69, -14, 50)
	door = [cx, 0, d - 1, 20, 34]


# ------------------------------------------------------------------ the landing

## A ferry over a river: the stage, a flat boat on its rope that takes a cart, a bell to call him from the other side, the fares on a board.
## Like the jetty: over water, its front is the land's end, its ground line is the water's.
func _ferry_stage() -> void:
	_begin()
	afloat = true
	var y := 7
	var z1 := d - 4
	var zs := 92                                                    # where the stage ends and the boat begins
	for z in range(zs + 2, z1, 22):
		for x: int in [-19, 19]:
			pole(x, z, y - 1, 2, &"goak")
		bx(-20, y - 2, z - 1, 20, y - 1, z + 1, &"goak")
	for iz in range(zs, z1 + 1):
		for ix in range(-19, 20):
			shade(at(ix), y, iz, &"goak" if posmod(iz, 6) == 5 else &"plank", posmod(iz / 6, 3))
			if absi(ix) in [12, 13]:
				put(at(ix), y - 1, iz, &"goak")
	for r: int in [-19, 19]:                                         # a rail on both hands
		for z2: int in [zs + 2, zs + 24, zs + 46]:
			pole(r, z2, y + 16, 1, &"goak")
		bx(r, y + 15, zs + 2, r, y + 16, zs + 46, &"goak")
	var zb0 := 12 + int(rnd(5) * 2.99) * 7                                                   # the boat
	var zb1 := zs - 5
	for iz2 in range(zb0, zb1 + 1):
		var e := mini(iz2 - zb0, zb1 - iz2)
		var bottom := -4 + maxi(0, 7 - e) 
		for ix2 in range(-20, 21):
			for yy in range(bottom, 5):
				put(at(ix2), yy, iz2, &"doak")
			shade(at(ix2), 5, iz2, &"plank", posmod(iz2 / 5, 3))
			if absi(ix2) > 17:
				for y2 in range(6, 13):
					put(at(ix2), y2, iz2, &"rpaint" if y2 == 12 else &"oak")
	for iz3 in range(zb1 + 1, zs + 6):                                  # her flap lies on the stage
		var yf := 6 if iz3 < zs - 1 else y + 1
		bx(-13, yf, iz3, 13, yf, iz3, &"plank")
	bx(-13, 6, zb1 - 3, 13, 6, zb1, &"oak")
	bar(Vector3(-13, 7, zb0 + 1), Vector3(-13, 20, zb0 - 6), 0.8, &"oak")      # the other one is up
	bar(Vector3(13, 7, zb0 + 1), Vector3(13, 20, zb0 - 6), 0.8, &"oak")
	for q in 7:
		bx(-13, 7 + q * 2, zb0 + 1 - q, 13, 8 + q * 2, zb0 + 1 - q, &"plank")
	for zp: int in [4, zs - 2]:                                       # the rope over the river, on its two posts, and her blocks on it
		pole(25, zp, 32, 2, &"goak")
	bar(Vector3(25, 27, 4), Vector3(25, 25, 48), 0.6, &"rope")
	bar(Vector3(25, 25, 48), Vector3(25, 27, zs - 2), 0.6, &"rope")
	for zk: int in [zb0 + 14, zb1 - 14]:
		pole2(19, zk, 6, 25)
		bx(19, 24, zk, 25, 26, zk, IRON)
	bar(Vector3(25, 27, zs - 2), Vector3(25, -2, zs + 16), 0.6, &"rope")
	var bt := z1 - 8                                                # the bell under its little roof, at the land's end
	for bxx: int in [-34, -24]:
		pole(bxx, bt, 40, 1)
	bx(-35, 38, bt, -23, 40, bt, &"oak")
	for g in 9:
		bx(-38 + g, 41 + mini(g, 8), bt - 5, -20 - g, 42 + mini(g, 8), bt + 5, roof_g())
	tub(-29, bt, 27, 29, 0.0, 4.4, &"ochre")
	tub(-29, bt, 30, 35, 0.0, 3.2, &"ochre")
	bx(-29, 36, bt, -29, 38, bt, IRON)
	bx(-29, 14, bt, -29, 27, bt, &"rope")
	pole(28, bt, 30, 1)                                             # what it costs: a man, a beast, a cart
	bx(21, 17, bt + 1, 35, 31, bt + 1, &"plank")
	for m in 3:
		bx(24, 19 + m * 4, bt + 2, 24 + 2 + m * 3, 20 + m * 4, bt + 2, &"whitewash")
	lamp(28, bt, 34, -4)
	bx(28, 31, bt, 28, 39, bt, &"oak")
	bx(-36, 5, zs + 26, -24, 6, zs + 30, &"plank")                    # his bench on the bank, a pole and a bucket by it
	for lb: int in [-35, -25]:
		pole(lb, zs + 28, 4, 1)
	bar(Vector3(-16, 7, zb0 + 8), Vector3(-15, 9, zb1 - 4), 0.7, &"wood")
	if rnd(3) < 0.5:                                                 # a roof over his bench
		for hx: int in [-37, -23]:
			for hz: int in [zs + 20, zs + 38]:
				pole(hx, hz, 38, 1)
		slope(-40, -20, zs + 17, zs + 41, 44, 38, roof_g())
	if rnd(4) < 0.5:
		_barrel(at(10), 6, zb0 + 12)
	else:
		_sack(at(10), 6, zb0 + 12)
		_sack(at(3), 6, zb0 + 13)
	works_at("ferry", 13, zb0 + 34, 25, zb0 + 34, 6)
	works_at("bell", -14, bt + 1, -29, bt, y + 1)
	works_at("wait", -13, zs + 28, -25, zs + 28, y + 1)
	door = [cx, y + 1, z1, 26, 34]


func pole2(x: int, z: int, y0: int, y1: int) -> void:
	bx(x, y0, z, x, y1, z, &"oak")


## Fish or hams in the smoke: a narrow tall hut, tarred by its own work, a fire on the floor, rods full of fish; a rail of them outside.
func _smokehouse() -> void:
	_begin()
	var x0 := -24
	var x1 := 24
	var z0 := 14
	var z1 := 56 + int(rnd(4) * 2.99) * 5
	var wall: StringName = [&"daub", &"logwall", &"drystone", &"brick"][wealth]
	_walls(cx + x0, z0, cx + x1, z1, 46, 74, 5, wall, &"cobble", false, 4)
	_gable(cx + x0, z0, cx + x1, z1, 46, 74, 5, &"shingle" if wealth < 3 else &"slate", false)
	for z in range((z0 + z1) / 2 - 10, (z0 + z1) / 2 + 11):               # the louvre along the ridge: smoke has blackened it
		for x in range(-7, 8):
			for y in range(72, 86):
				var cap := 85 - absi(x)
				if y <= cap and (y > cap - 3 or (absi(x) == 5 and y < 80 and posmod(y, 3) != 0)):
					put(cx + x, y, z, &"soot" if y < 78 else &"char")
	smoke = Vector3i(cx, 86, (z0 + z1) / 2)
	for e: int in [(z0 + z1) / 2 - 10, (z0 + z1) / 2 + 10]:
		box(cx - 6, 70, e, cx + 6, 80, e, &"soot")
	doorway(cx, 1, z1 - 4, z1 + 1, 20, 32, &"oak")
	for y2 in range(1, 32):                                          # the door stands open, back against the wall
		for x2 in range(11, 21):
			put(at(x2 + 1), y2, z1 + 2, &"plank" if posmod(y2, 13) != 5 else IRON)
	_fire(cx, 1, z0 + 18, 5, 5)
	for r in 3:                                                      # the rods over a head's height, hung full
		var yr := 40 + (r % 2) * 7
		var zr := z0 + 10 + r * 10
		bx(-20, yr, zr, 20, yr, zr, &"oak")
		for f in 9:
			if absi(-18 + f * 4) > 2 or r > 0:
				bx(-18 + f * 4, yr - 6, zr, -17 + f * 4, yr - 1, zr, [&"ochre", &"pot", &"lead"][(f + r) % 3])
	var zz := 80                                                     # the rail outside: what waits for its turn
	var n := 1 + int(rnd(3) * 2.0)
	for p in n + 1:
		pole(-39 + p * 13, zz, 28, 1)
	bx(-39, 27, zz, -39 + n * 13, 28, zz, &"oak")
	for f2 in n * 4 - 1:
		if posmod(f2, 4) != 3:
			bx(-36 + f2 * 3, 19 + f2 % 2, zz, -35 + f2 * 3, 26, zz, &"linen" if f2 % 3 == 0 else &"lead")
	for c in 6 + int(rnd(5) * 9.0):                                    # alder for the fire, along the wall
		bx(28, (c / 5) * 4, 16 + (c % 5) * 8, 36, 3 + (c / 5) * 4, 22 + (c % 5) * 8, &"bark" if c % 3 != 0 else &"freshoak")
	pole(24, zz + 2, 34, 1)
	lamp(24, zz + 2, 26, -4)
	works_at("hang", 0, z0 + 36, 0, z0 + 20, 1)
	works_at("rail", -33, zz + 10, -33, zz)


# ------------------------------------------------------------------ the forges and the posting yard

## A frame a horse is shod in: four posts, a band under her, a bar for the hoof; the anvil, a pan of coals, shoes on a rail.
func _shoeing_frame() -> void:
	_begin()
	var z0 := 24
	var z1 := 62
	var roofed := rnd(2) < 0.6
	for x: int in [-14, 14]:
		for z: int in [z0, z1]:
			pole(x, z, 44, 2)
		bx(x, 42, z0, x, 44, z1, &"oak")
		bx(x, 19, z0, x, 21, z1, &"oak")
		for r in range(z0 + 10, z1 - 8, 12):                           # rollers the band is wound on
			bx(x, 26, r, x, 27, r + 1, &"rope")
	for z2: int in [z0, z1]:
		bx(-14, 42, z2, 14, 44, z2, &"oak")
	bx(-13, 40, z0 + 14, -13, 41, z0 + 24, &"belt")                    # the band, wound up while nobody stands in it
	bx(13, 40, z0 + 14, 13, 41, z0 + 24, &"belt")
	for x2 in range(-13, 14):
		var sag := 43 - int(5.0 * (1.0 - pow(float(x2) / 13.0, 2.0)))
		bx(x2, sag - 1, z0 + 14, x2, sag, z0 + 24, &"belt")
	bx(-2, 28, z0 - 1, 2, 34, z0 - 1, IRON)                           # the ring at her head, on a board
	bx(-14, 29, z0, 14, 33, z0, &"plank")
	if roofed:
		for x3: int in [-14, 14]:
			for z3: int in [z0, z1]:
				bx(x3 - 1, 44, z3 - 1, x3 + 1, 50, z3 + 1, &"oak")
		for x4: int in [-14, 14]:
			for z4 in range(z0, z1 + 1):
				bx(x4, 49, z4, x4, 50, z4, &"oak")
			for zg in range(z0, z1 + 1):
				bx(x4, 50, zg, x4, 64 - absi(zg - 43) * 14 / 24, zg, &"plank")
		_gable(cx - 14, z0, cx + 14, z1, 50, 66, 6, roof_g())
	tub(36, 40, -4, 8, 0.0, 6.0, &"trunk")                             # the anvil on its block
	bx(32, 9, 38, 40, 11, 42, &"lead")
	bx(30, 12, 38, 42, 14, 42, &"lead")
	bx(43, 13, 39, 45, 14, 41, &"lead")
	bx(33, 15, 40, 37, 15, 41, IRON)
	for a: int in [-4, 4]:                                             # coals in a pan on legs
		for b: int in [-4, 4]:
			bx(36 + a, 0, 22 + b, 36 + a, 9, 22 + b, IRON)
	tub(36, 22, 8, 11, 0.0, 6.4, IRON)
	tub(36, 22, 11, 12, 0.0, 5.0, &"ember")
	bar(Vector3(38, 12, 24), Vector3(43, 18, 30), 0.5, IRON)
	tub(38, 68, 0, 8, 0.0, 5.0, &"plank")                               # the quenching bucket
	tub(38, 68, 8, 8, 0.0, 4.0, &"tunic")
	var n := 4 + int(rnd(3) * 4.0)                                    # shoes on their rail, over against it
	pole(-34, 30, 26, 1)
	pole(-34, 30 + n * 6, 26, 1)
	bx(-34, 24, 30, -34, 25, 30 + n * 6, &"oak")
	for k in n - 1:
		var zs := 34 + k * 6
		bx(-33, 19, zs, -33, 24, zs, IRON)
		bx(-33, 19, zs + 3, -33, 24, zs + 3, IRON)
		bx(-33, 23, zs, -33, 24, zs + 3, IRON)
	bx(-37, 0, 34, -31, 5, 44, &"plank")
	lamp(14, z1, 34, 5)
	works_at("shoe", 22, 50, 14, 46)
	works_at("anvil", 36, 52, 36, 40)      # theme-lint: ok, a name the theme's own table of hours or beasts is asked by
	works_at("hold", 0, 14, 0, z0)
	keeps.append(["horse", cx, 44, 10])      # theme-lint: ok, a name the theme's own table of hours or beasts is asked by
	door = [cx, 0, d - 1, 24, 40]


## A bar across the road, weighted with a stone, up by day; its keeper's hut with a bench and a lamp. ctx.shut: it is down.
func _road_bar() -> void:
	_begin()
	var px := -30
	var z := 20
	for s: int in [-3, 3]:
		bx(px - 2, -Y0, z + s - 1, px + 2, 22, z + s + 1, &"oak")
	bx(px, 17, z - 4, px, 18, z + 4, IRON)
	bx(px - 3, 23, z - 4, px + 3, 23, z + 4, &"oak")
	var down := Vector2(1.0, 0.0) if shut else Vector2(cos(1.36), sin(1.36))
	var tip := Vector3(px + down.x * 66.0, 17.0 + down.y * 66.0, z)
	var butt := Vector3(px - down.x * 13.0, 17.0 - down.y * 13.0, z)
	for k in 160:                                                     # painted in bands, thinner toward its end
		var t := float(k) / 159.0
		var p := butt.lerp(tip, t)
		var r := lerpf(1.9, 1.0, t)
		for a in range(-2, 3):
			for b in range(-2, 3):
				for c in range(-2, 3):
					if Vector3(a, b, c).length() <= r:
						put(at(roundi(p.x) + a), roundi(p.y) + b, roundi(p.z) + c, &"rpaint" if posmod(int(t * 9.0), 2) == 0 else &"whitewash")
	var bw := Vector3i(roundi(butt.x), roundi(butt.y), z)               # its weight
	bx(bw.x - 5, bw.y - 5, z - 2, bw.x + 1, bw.y + 1, z + 2, &"ashlar")
	bx(bw.x - 5, bw.y - 2, z - 3, bw.x + 1, bw.y - 1, z + 3, IRON)
	pole(36, z, 14, 2)                                                 # the forked post it comes down on
	for s2: int in [-2, 2]:
		bx(35, 14, z + s2, 37, 20, z + s2, &"oak")
	var hx := -46                                                     # the keeper's hut behind the post
	var wall: StringName = [&"plank", &"plank", &"logwall", &"brick"][wealth]
	bx(hx - 11, -4, 6, hx + 11, 0, 30, &"plank")
	bx(hx - 11, 1, 6, hx - 10, 36, 30, wall)
	bx(hx + 10, 1, 6, hx + 11, 36, 30, wall)
	bx(hx - 11, 1, 6, hx + 11, 36, 7, wall)
	bx(hx - 11, 33, 29, hx + 11, 36, 30, wall)
	bx(hx + 10, 18, 14, hx + 11, 26, 22, &"oak")                         # he looks out at the road by it
	for z4 in range(16, 21):
		for y4 in range(20, 25):
			for x4: int in [hx + 10, hx + 11]:
				gone(at(x4), y4, z4)
	for q in 15:
		bx(hx - 14, 37 + q / 2, 3 + q, hx + 14, 38 + q / 2, 3 + q, roof_g())
		bx(hx - 14, 37 + q / 2, 33 - q, hx + 14, 38 + q / 2, 33 - q, roof_g())
	for q2 in range(6, 31):
		for e: int in [hx - 11, hx + 10]:
			bx(e, 37, q2, e + 1, maxi(37, 38 + (13 - absi(q2 - 18)) / 2), q2, wall)
	bx(hx - 8, 6, 8, hx + 8, 7, 13, &"plank")                            # a seat in it
	for l: int in [hx - 7, hx + 7]:
		bx(l, 1, 9, l, 5, 12, &"oak")
	bx(px - 2, 24, z, px - 2, 34, z, &"oak")
	bx(px - 2, 23, z, px - 2, 24, z, &"oak")
	lamp(px - 2, z, 28, 4)
	if rnd(2) < 0.5:                                                   # the strongbox on its stand, or a heap of stones for the road
		pole(46, 26, 12, 2)
		bx(42, 13, 23, 50, 19, 29, &"oak")
		bx(42, 16, 30, 50, 16, 30, IRON)
	else:
		heap(48, 22, 9.0, 8.0, [&"cobble", &"rubble"], 0.3)
	for k3 in int(rnd(3) * 2.99):                                       # what was left in pledge
		_barrel(at(44 + k3 * 11), 0, 39)
	works_at("bar", px + 5, z + 12, px + 1, z)
	works_at("sit", hx, 24, hx, 12, 1)
	door = [cx, 0, d - 1, 40, 44]


# ------------------------------------------------------------------ the mill

## A hoist for sacks: a loft on legs with a beam out over the cart's place, a wheel to wind by, a sack always half way up.
func _sack_hoist() -> void:
	_begin()
	var x1 := 20
	var z0 := 12
	var z1 := 46
	for x: int in [-x1, x1]:
		for z: int in [z0, z1]:
			pole(x, z, 86, 2)
		bar(Vector3(x, 14, z0), Vector3(x, 48, z1), 1.0)
		bar(Vector3(x, 14, z1), Vector3(x, 48, z0), 1.0)
		bx(x, 50, z0, x, 53, z1, &"oak")
	for z2: int in [z0, z1]:
		bx(-x1, 50, z2, x1, 53, z2, &"oak")
	for iz in range(z0 - 2, z1 + 3):
		for ix in range(-x1 - 2, x1 + 3):
			shade(at(ix), 54, iz, &"plank", posmod(iz / 5, 3))
	for x2: int in [-x1, x1]:                                           # its sides boarded to the breast
		bx(x2, 55, z0, x2, 70, z1, &"plank")
	bx(-x1, 55, z0, x1, 84, z0, &"plank")
	bx(-x1, 84, z0, -x1, 87, z1, &"oak")
	bx(x1, 84, z0, x1, 87, z1, &"oak")
	for g: int in [z0, z1]:                                              # gables under the ridge, which runs out to the front
		for ix2 in range(-x1, x1 + 1):
			if g == z0 or absi(ix2) > 0:
				bx(ix2, 84, g, ix2, 107 - absi(ix2), g, &"plank")
	_gable(cx - x1, z0, cx + x1, z1, 84, 108, 5, roof_g(), false)
	bx(-2, 96, z0, 2, 100, 78, &"oak")                                  # the beam and its wheel
	for a in range(-5, 6):
		for b in range(-5, 6):
			var r := a * a + b * b
			if r <= 27 and (r > 12 or r < 3):
				put(cx, 90 + a, 72 + b, IRON if r < 3 else &"oak")
	bx(-1, 90, 72, 1, 97, 72, IRON)
	var ys := 14 + int(rnd(2) * 16.0)                                   # the sack on its way
	bx(0, ys + 9, 77, 0, 92, 77, &"rope")
	bx(0, 92, 73, 0, 95, 77, &"rope")
	_sack(cx, ys, 77)
	bx(-9, 66, 24, 9, 68, 26, &"oak")                                    # the drum in the loft, its spokes
	for e: int in [-10, 10]:
		pole2(e, 25, 55, 68)
		for q in range(-7, 8):
			bx(e, 67 + q, 25, e, 67 + q, 25, &"oak")
			bx(e, 67, 25 + q, e, 67, 25 + q, &"oak")
	bar(Vector3(0, 68, 27), Vector3(0, 95, 70), 0.5, &"rope")
	for k in 3 + int(rnd(3) * 4.0):
		_sack(cx - 12 + (k % 4) * 8, 55 + (k / 4) * 9, 36)
	for k2 in 4 + int(rnd(4) * 4.0):                                     # what waits below, in the dry
		_sack(at(-10 + (k2 % 4) * 7), (k2 / 4) * 9, 18 + (k2 / 4) * 2)
	for l: int in [-5, 5]:                                               # the ladder at its flank
		bar(Vector3(x1 + 14, 0, 28 + l), Vector3(x1 + 3, 60, 28 + l), 0.8)
	for r2 in 9:
		var t := (float(r2) + 0.6) / 9.4
		var lx := roundi(lerpf(x1 + 14, x1 + 3, t))
		bx(lx, roundi(60.0 * t), 23, lx, roundi(60.0 * t), 33, &"plank")
	lamp(-x1, z1, 40, -4)
	works_at("load", 12, 74, 0, 77)
	works_at("wait", -14, 60, 0, 77)
	door = [cx, 0, d - 1, 24, 34]


## What a forge throws out: black glass in lumps, a tongue of it still red at the end where the last pot was tipped, the pot and its hook.
func _slag_heap() -> void:
	_begin()
	var hh := 30.0 + rnd(2) * 12.0
	heap(-12, 44, 42.0, hh, [&"flint", &"basalt", &"basalt", &"sridge", &"char"], 0.7)
	heap(24, 34, 26.0, hh * 0.55, [&"flint", &"basalt", &"soot"], 0.7)
	for k in 60:                                                         # the run of the last pot, cooling downward
		var t := float(k) / 59.0
		var x := roundi(lerpf(-8.0, 14.0 + 6.0 * sin(t * 5.0), t))
		var z := roundi(lerpf(46.0, 82.0, t))
		var top := vol.get_column_top(at(x), z) - Y0
		if top < -3:
			top = -1
		for a in range(-2 - int(t * 3.0), 3 + int(t * 3.0)):
			var hot := VoxelVolume.hash3(x + a, k / 3, sd % 31) < 0.75 - t * 0.55 and absi(a) < 3
			var y2 := maxi(vol.get_column_top(at(x + a), z) - Y0, -1)
			if y2 <= top + 1:
				put(at(x + a), y2 + 1 if y2 < top + 1 and k % 2 == 0 else maxi(y2, 0), z, &"ember" if hot else &"basalt")
	tub(34, 74, 0, 2, 4.0, 7.4, IRON)                                    # the pot on its side of the way, the long hook
	tub(34, 74, 2, 9, 5.4, 7.4, IRON)
	tub(34, 74, 0, 4, 0.0, 6.0, &"basalt")
	bar(Vector3(26, 1, 84), Vector3(48, 2, 86), 0.7, IRON)
	for q in 3 + int(rnd(3) * 4.0):                                      # cakes it was broken into, stacked for the roads
		bx(-52 + (q % 3) * 9, (q / 3) * 5, 82, -45 + (q % 3) * 9, (q / 3) * 5 + 4, 90, &"slate" if q % 2 == 0 else &"basalt")
	works_at("tip", 22, 84, 12, 76)
	works_at("break", -40, 96, -40, 88)
	door = [cx, 0, d - 1, 20, 34]


# ------------------------------------------------------------------ cloth

const DYES: Array[int] = [0, 1, 2]


## Vats in a row, each its colour, two over a fire; behind them cloth from the poles, before them the gutter that shows what they did today.
func _dye_vats() -> void:
	_begin()
	var n := 3 + int(rnd(2) * 1.99)
	var step := 33
	var first := -((n - 1) * step) / 2
	var shift := int(rnd(3) * 3.0)
	for k in n:
		var x := first + k * step
		var hot := k < 2
		if hot:
			tub(x, 48, -4, 7, 0.0, 14.0, &"brick")
			bx(x - 4, 1, 58, x + 4, 5, 62, &"ember")
			bx(x - 5, 6, 58, x + 5, 7, 62, &"brick")
		var y0 := 8 if hot else 0
		tub(x, 48, y0, y0 + 14, 10.0, 13.0, &"plank")
		tub(x, 48, y0, y0 + 11, 0.0, 10.0, &"oak")
		for ring: int in [y0 + 3, y0 + 11]:
			tub(x, 48, ring, ring, 12.6, 13.4, IRON)
		for iz in range(38, 59):
			for ix in range(x - 10, x + 11):
				if Vector2(ix - x, iz - 48).length() <= 10.0:
					shade(at(ix), y0 + 12, iz, &"rug", DYES[(k + shift) % 3])
		if k % 2 == 0:                                                     # the staff in it
			bar(Vector3(x + 3, y0 + 9, 46), Vector3(x + 9, y0 + 32, 40), 0.8, &"wood")
	var hh := 52                                                          # the poles behind
	for p in 4:
		pole(-60 + p * 40, 14, hh, 1)
	bx(-60, hh - 1, 14, 60, hh, 14, &"oak")
	var x2 := -56
	var c := shift
	while x2 < 50:
		var ww := 9 + int(VoxelVolume.hash3(x2, 7, sd % 91) * 8.0)
		var bot := 12 + int(VoxelVolume.hash3(x2, 9, sd % 91) * 14.0)
		for ix2 in range(x2, mini(x2 + ww, 58)):
			var fold := 1 if posmod(ix2, 5) == 0 else 0
			for y in range(bot + fold, hh - 1):
				shade(at(ix2), y, 14, &"rug", DYES[c % 3])
				if fold == 1 and y < hh - 4:
					shade(at(ix2), y, 15, &"rug", DYES[c % 3])
			bx(ix2, hh + 1, 13, ix2, hh + 1, 15, &"linen")
			shade(at(ix2), hh + 1, 14, &"rug", DYES[c % 3])
		x2 += ww + 3
		c += 1
	for ix3 in range(first - 16, first + (n - 1) * step + 17):              # the gutter
		for z: int in [68, 69, 75, 76]:
			stone(at(ix3), 0, z, &"cobble", ix3, 4, 9)
			put(at(ix3), -1, z, &"found")
		var near := clampi(roundi(float(ix3 - first) / float(step)), 0, n - 1)
		for z2 in range(70, 75):
			put(at(ix3), -1, z2, &"found")
			if VoxelVolume.hash3(ix3 / 2, 2, z2) < 0.8:
				shade(at(ix3), 0, z2, &"rug", DYES[(near + shift) % 3])
			else:
				put(at(ix3), 0, z2, &"cobble")
	basket(30, 82, &"linen")
	basket(-34, 83, &"rpaint")
	lamp(-20, 14, 40, 4)
	smoke = Vector3i(at(first), 24, 48)
	works_at("stir", first + 16, 62, first + 4, 50)
	works_at("stir", first + step * (n - 1) + 1, 66, first + step * (n - 1), 50)
	works_at("hang", 0, 26, 0, 14)
	door = [cx, 0, d - 1, 24, 34]


## Where the flock loses its coat: a floor of boards, hurdles behind to catch them in, fleeces, the great sack in its frame.
func _shearing_floor() -> void:
	_begin()
	for iz in range(44, 85):
		for ix in range(-34, 21):
			shade(at(ix), 0, iz, &"plank", posmod(iz / 5, 3))
			if posmod(ix + 34, 18) < 3:
				bx(ix, -4, iz, ix, -1, iz, &"oak")
	hurdle(-40, 6, 24, 6, 14)                                            # the catching pen, its gap to the boards
	hurdle(-40, 6, -40, 38, 14)
	hurdle(24, 6, 24, 38, 14)
	hurdle(-40, 38, -16, 38, 14)
	hurdle(2, 38, 24, 38, 14)
	keeps.append(["sheep", at(-8), 22, 13])
	for px: int in [32, 50]:                                              # the wool sack, trodden full from above
		for pz: int in [52, 70]:
			pole(px, pz, 44, 1)
		bx(px, 42, 52, px, 44, 70, &"oak")
	bx(32, 42, 52, 50, 44, 52, &"oak")
	bx(32, 42, 70, 50, 44, 70, &"oak")
	var full := 14 + int(rnd(2) * 22.0)
	for y in range(4, 43):
		var r := 7.4 - (0.0 if y > 7 else float(8 - y) * 0.7) + (0.8 if y < full else -0.6)
		tub(41, 61, y, y, 0.0 if y < 6 or y == full else r - 1.6, r, &"linen")
	for a: int in [-8, 8]:
		bx(41 + a, 42, 61, 41 + signi(a) * 6, 42, 61, &"rope")
		bx(41, 42, 61 + a, 41, 42, 61 + signi(a) * 6, &"rope")
	var n := 3 + int(rnd(3) * 5.0)                                        # fleeces, rolled
	for k in n:
		tub(-26 + (k % 4) * 9, 80 - (k / 4) * 3, 1 + (k / 4) * 5, 5 + (k / 4) * 5, 0.0, 4.2, &"whitewash" if k % 5 != 3 else &"soot")
	for st: Vector2i in [Vector2i(8, 56), Vector2i(-29, 50)]:                 # two stools, shears on them
		bx(st.x, 1, st.y, st.x + 6, 6, st.y + 6, &"oak")
		bx(st.x + 1, 7, st.y + 2, st.x + 5, 7, st.y + 2, IRON)
		bx(st.x + 1, 7, st.y + 4, st.x + 5, 7, st.y + 4, IRON)
	for l: int in [-34, 20]:                                              # a cloth over it against the sun, or the bare posts
		for z2: int in [44, 84]:
			pole(l, z2, 46 if z2 == 44 else 40, 1)
	if rnd(4) < 0.6:
		for iz2 in range(44, 85):
			for ix2 in range(-34, 21):
				var sag := int(4.0 * sin(PI * float(ix2 + 34) / 54.0) * sin(PI * float(iz2 - 44) / 40.0))
				var yc := roundi(lerpf(47.0, 41.0, float(iz2 - 44) / 40.0)) - sag
				put(at(ix2), yc, iz2, &"linen")
				put(at(ix2), yc - 1, iz2, &"linen")
	else:
		bx(-34, 46, 44, 20, 47, 44, &"oak")
	lamp(20, 84, 32, -4)
	works_at("shear", 1, 59, 10, 59, 1)
	works_at("shear", -15, 53, -26, 53, 1)
	works_at("tread", 41, 80, 41, 61)
	door = [cx, 0, d - 1, 22, 34]


# ------------------------------------------------------------------ the market, the pens, the orchard

## The scales everybody trusts: a hipped roof on four posts, the great beam with a bale on one board and the town's weights on the other, the clerk's desk.
func _weigh_house() -> void:
	_begin()
	var r := 42
	var zc := 56
	for iz in range(zc - r, zc + r + 1):
		for ix in range(-r, r + 1):
			for y in range(-6, 1):
				stone(at(ix), y, iz, &"found" if y < 0 else &"slab", ix, 5, 12)
			if maxi(absi(ix), absi(iz - zc)) <= r - 4:
				stone(at(ix), 1, iz, &"slab", ix + iz / 12 * 6, 5, 12)
	var stone_posts := wealth > 1
	for x: int in [-r + 8, r - 8]:
		for z: int in [zc - r + 8, zc + r - 8]:
			if stone_posts:
				tub(x, z, 1, 52, 0.0, 4.0, &"ashlar")
				bx(x - 5, 1, z - 5, x + 5, 2, z + 5, &"ashlar")
				bx(x - 5, 50, z - 5, x + 5, 52, z + 5, &"ashlar")
			else:
				post(at(x), 1, z, 52, 2, &"oak")
				bar(Vector3(x, 40, z), Vector3(x - signi(x) * 12, 52, z), 1.2)
		bx(x - 1, 52, zc - r + 8, x + 1, 55, zc + r - 8, &"oak")
	for z2: int in [zc - r + 8, zc, zc + r - 8]:
		bx(-r + 8, 52, z2 - 1, r - 8, 55, z2 + 1, &"oak")
	var g: StringName = &"tile" if wealth > 0 else &"shingle"
	for iz2 in range(zc - r - 2, zc + r + 3):                              # the roof, hipped, a lantern turret on it
		for ix2 in range(-r - 2, r + 3):
			var e := mini(r + 2 - absi(ix2), r + 2 - absi(iz2 - zc))
			var top := 51 + e * 3 / 4
			if e > 34:
				continue
			for t in 4:
				shade(at(ix2), top - t, iz2, g, (e / 5) % 3 + int(VoxelVolume.hash3(ix2, t, iz2) * 1.6))
	bx(-9, 73, zc - 9, 9, 79, zc + 9, &"oak")
	for tx: int in [-8, 8]:
		for tz: int in [-8, 8]:
			bx(tx, 79, zc + tz, tx, 92, zc + tz, &"oak")
	for q in 11:
		bx(-11 + q, 92 + q, zc - 11 + q, 11 - q, 93 + q, zc + 11 - q, g)
	tub(0, zc, 86, 88, 0.0, 3.6, &"ochre")
	tub(0, zc, 89, 92, 0.0, 2.4, &"ochre")
	var low := 3 if rnd(2) < 0.5 else -3                                  # the beam, tongue and boards; one side is down
	bx(-1, 45, zc, 1, 52, zc, IRON)
	bar(Vector3(-24, 43 - low, zc), Vector3(24, 43 + low, zc), 1.6, &"oak")
	bx(-1, 39, zc - 1, 1, 47, zc + 1, IRON)
	for s: int in [-1, 1]:
		var yb := 9 + s * low
		bx(s * 23, 34, zc, s * 23, 42 + s * low, zc, IRON)
		for c: Vector2i in [Vector2i(-9, -9), Vector2i(9, -9), Vector2i(-9, 9), Vector2i(9, 9)]:
			bar(Vector3(s * 23, 36, zc), Vector3(s * 23 + c.x, yb, zc + c.y), 0.5, &"rope")
		bx(s * 23 - 10, yb - 1, zc - 10, s * 23 + 10, yb, zc + 10, &"plank")
	bx(-29, 10 - low, zc - 6, -17, 19 - low, zc + 6, &"linen")                 # a bale, corded
	bx(-29, 14 - low, zc - 7, -17, 14 - low, zc + 7, &"rope")
	for k in 3:
		tub(17 + k * 6, zc - 3 + (k % 2) * 6, 10 + low, 14 + low - k, 0.0, 2.8, IRON)
	var zd := zc - r + 8                                                 # weights in their order on a shelf, the desk with the book
	bx(-28, 2, zd - 3, 8, 8, zd + 3, &"oak")
	for k2 in 6:
		tub(-24 + k2 * 6, zd, 9, 9 + k2, 0.0, 1.4 + float(k2) * 0.25, IRON)
	bx(16, 2, zd - 4, 28, 15, zd + 4, &"oak")
	bx(15, 16, zd - 5, 29, 16, zd + 5, &"plank")
	bx(19, 17, zd - 2, 25, 17, zd + 2, &"linen")
	for sm: Array in [[&"linen", 0], [&"hay", 1]]:                          # the town's own measures, open to whoever doubts
		tub(34 - int(sm[1]) * 2, zc + 12 - int(sm[1]) * 16, 2, 7 + int(sm[1]) * 2, 0.0, 4.0 + float(sm[1]), IRON if sm[1] == 0 else &"plank")
	_lantern(at(0), 38 - 4, zc + 16) if filled(at(0), 52, zc + 16) else lamp(-r + 9, zc + r - 8, 34, 5)
	works_at("weigh", 2, zc + 15, 14, zc + 2, 2)
	works_at("clerk", 22, zd + 12, 22, zd, 2)
	works_at("measure", 24, zc + 22, 33, zc + 12, 2)
	door = [cx, 0, d - 1, 30, 36]


## Beasts sold by the head: four pens of rails about one lane, each with its gate on the lane, water between two, hay; at its end the ramp to load by.
func _great_pens() -> void:
	_begin()
	var x1 := w / 2 - 8
	var z0 := 40
	var z1 := d - 20
	var zm := (z0 + z1) / 2
	var hh := 21
	rails(-x1, z0, -16, z0, hh)
	rails(16, z0, x1, z0, hh)
	rails(-x1, z1, -16, z1, hh)
	rails(16, z1, x1, z1, hh)
	rails(-x1, zm, -16, zm, hh)
	rails(16, zm, x1, zm, hh)
	for x: int in [-x1, x1]:
		rails(x, z0, x, z1, hh)
	var gates: Array = []
	for s: int in [-1, 1]:
		for h2 in 2:
			var za: int = z0 if h2 == 0 else zm
			var zb: int = zm if h2 == 0 else z1
			var gz := za + 14 + int(rnd(2 + h2 + (s + 1)) * 24.0)              # the gap, its gate swung into the pen
			rails(s * 16, za, s * 16, gz, hh)
			rails(s * 16, gz + 22, s * 16, zb, hh)
			for y: int in [4, 10, 16]:
				bar(Vector3(s * 17, y, gz + 1), Vector3(s * 37, y, gz - 3), 0.8)
			bar(Vector3(s * 37, 2, gz - 3), Vector3(s * 37, 18, gz - 3), 0.9)
			bar(Vector3(s * 18, 4, gz + 1), Vector3(s * 36, 16, gz - 3), 0.6)
			gates.append([s, za, zb, gz])
			keeps.append(["cattle", at(s * (16 + x1) / 2), (za + zb) / 2 + 6, 20])
			var mz := zb - 9 if h2 == 0 else za + 6                          # hay against the middle rail
			var mx := s * (x1 - 30)
			bx(mx - 14, 0, mz - 2, mx + 14, 9, mz + 4, &"oak")
			bx(mx - 13, 3, mz - 1, mx + 13, 12, mz + 3, &"hay")
	for s2: int in [-1, 1]:                                                # troughs that serve two pens, under the middle rail
		var tx := s2 * (16 + 20)
		bx(tx - 10, -3, zm - 9, tx + 10, 7, zm + 9, &"plank" if wealth < 2 else &"ashlar")
		bx(tx - 8, 6, zm - 7, tx + 8, 7, zm - 2, &"tunic")
		bx(tx - 8, 6, zm + 2, tx + 8, 7, zm + 7, &"tunic")
	rails(-16, 8, -16, z0, hh)                                             # the ramp at the lane's end
	rails(16, 8, 16, z0, hh)
	for z in range(6, z0 + 1):
		var yr := roundi(lerpf(15.0, 0.0, clampf(float(z - 16) / float(z0 - 16), 0.0, 1.0)))
		bx(-14, maxi(yr - 3, 0) if yr < 14 else 11, z, 14, yr, z, &"plank" if posmod(z, 6) > 0 else &"oak")
	for px: int in [-13, 0, 13]:
		for pz: int in [8, 20]:
			pole(px, pz, 11 if pz == 8 else 9, 1)
	pole(-16, z1 + 1, 34, 1)
	lamp(-16, z1 + 1, 27, 5)
	bx(18, 22, z1 - 1, 60, 23, z1 + 2, &"plank")                             # a broad top rail: who bids sits on it
	works_at("bid", 38, z1 + 9, 38, z1 - 20)
	works_at("drive", 6, zm, 16, zm)
	works_at("load", 0, z0 + 8, 0, 12)
	door = [cx, 0, d - 1, 24, 36]


## Apples to must: the round trough with the stone that runs in it, the press with its wooden screw and its cheese of pulp, tubs, baskets, barrels.
func _fruit_press() -> void:
	_begin()
	var zp := 30
	var xp := -22
	for x: int in [xp - 16, xp + 16]:                                      # the press
		bx(x - 2, -Y0, zp - 3, x + 2, 50, zp + 3, &"oak")
		bx(x - 3, 0, zp - 10, x + 3, 5, zp + 10, &"oak")
	bx(xp - 20, 44, zp - 4, xp + 20, 50, zp + 4, &"oak")
	bx(xp - 16, 4, zp - 10, xp + 16, 8, zp + 12, &"oak")
	bx(xp - 13, 9, zp - 10, xp + 13, 9, zp + 12, &"plank")
	for e: int in [xp - 14, xp + 14]:
		bx(e, 9, zp - 10, e, 11, zp + 12, &"plank")
	bx(xp - 14, 9, zp - 10, xp + 14, 11, zp - 10, &"plank")
	var layers := 3 + int(rnd(2) * 3.0)
	for l in layers:                                                       # pulp between cloths and straw
		bx(xp - 9, 10 + l * 4, zp - 7, xp + 9, 12 + l * 4, zp + 7, &"ochre")
		bx(xp - 10, 13 + l * 4, zp - 8, xp + 10, 13 + l * 4, zp + 8, &"straw")
	var yt := 14 + layers * 4
	bx(xp - 10, yt, zp - 8, xp + 10, yt + 2, zp + 8, &"plank")
	for y in range(yt + 3, 62):                                             # the screw, its bar
		tub(xp, zp, y, y, 0.0, 3.4 if posmod(y, 3) != 0 else 2.6, &"wood")
	bar(Vector3(xp - 1, yt + 6, zp), Vector3(xp + 6, yt + 6, zp + 24), 1.0, &"oak")
	tub(xp, zp + 19, 0, 6, 0.0, 6.4, &"plank")                                  # must in its tub
	tub(xp, zp + 19, 6, 6, 0.0, 5.0, &"pot")
	bx(xp - 1, 9, zp + 12, xp + 1, 9, zp + 15, &"plank")
	var xm := 26                                                          # the mill
	var zm := 32
	tub(xm, zm, -4, 6, 0.0, 19.0, &"ashlar")
	for iz in range(zm - 19, zm + 20):
		for ix in range(xm - 19, xm + 20):
			var q := Vector2(ix - xm, iz - zm).length()
			if q > 9.0 and q < 16.0:
				for y2 in range(4, 7):
					gone(at(ix), y2, iz)
				if VoxelVolume.hash3(ix, 5, iz) < 0.5:
					put(at(ix), 4, iz, &"ochre" if VoxelVolume.hash3(ix, 6, iz) < 0.7 else &"rpaint")
	for a in range(-10, 11):                                                # the running stone on its axle
		for b in range(-10, 11):
			if a * a + b * b <= 106:
				bx(xm + 11, 14 + a, zm + b, xm + 14, 14 + a, zm + b, &"cobble" if a * a + b * b < 90 else &"ashlar")
	pole(xm, zm, 24, 2)
	bx(xm - 2, 13, zm, xm + 26, 15, zm + 1, &"oak")
	for k in 3 + int(rnd(3) * 4.0):                                           # what comes in, what goes out
		basket(-44 + (k % 4) * 12, 70 + (k / 4) * 11, [&"rpaint", &"ochre", &"turf"][k % 3])
	for k2 in 2 + int(rnd(4) * 2.0):
		_barrel(at(18 + k2 * 11), 0, 72)
	if rnd(5) < 0.55:
		canopy(-46, 8, 46, 58, 62, 84)
		lamp(46, 58, 34, -5)
	else:
		pole(4, 14, 40, 1)
		lamp(4, 14, 32, -5)
	works_at("press", xp + 14, zp + 26, xp + 2, zp + 14)
	works_at("mill", xm + 1, zm + 27, xm, zm + 14)
	door = [cx, 0, d - 1, 20, 34]


# ------------------------------------------------------------------ smaller things (CT's second list)

## The heart and the inns: a long table outdoors, benches and stools at it, what was drunk still on it, a lantern over its end.
func _long_table() -> void:
	_begin()
	var ln := 26 + int(rnd(2) * 2.99) * 7
	var tables := 1 if rnd(3) < 0.55 else 2
	for t in tables:
		var zc := 26 + t * 40
		for x: int in [-ln + 5, 0, ln - 5]:                                 # trestles
			for s: int in [-1, 1]:
				bar(Vector3(x, 0, zc + s * 6), Vector3(x, 11, zc + s * 2), 0.8)
		bx(-ln, 12, zc - 6, ln, 13, zc + 6, &"plank")
		for bz: int in [zc - 14, zc + 11]:
			if bz < zc and rnd(4 + t) < 0.4:                                    # stools on this side
				for k in 4:
					tub(-ln + 9 + k * ((ln * 2 - 18) / 3), bz + 1, 0, 6, 0.0, 3.0, &"wood")
				continue
			bx(-ln + 2, 6, bz, ln - 2, 7, bz + 4, &"plank")
			for lx: int in [-ln + 5, ln - 5]:
				bx(lx, 0, bz + 1, lx + 1, 5, bz + 3, &"oak")
		for m in 3 + int(rnd(6 + t) * 4.0):                                       # mugs, a jug, a loaf
			var mx := -ln + 5 + m * 8
			tub(mx, zc + (3 if m % 2 == 0 else -3), 14, 16, 0.0, 1.2, &"pot" if m % 3 != 1 else &"lead")
		tub(2, zc, 14, 18, 0.0, 1.8, &"pot")
		bx(-10, 14, zc - 1, -5, 15, zc + 1, &"ochre")
	pole(ln + 6, 26, 44, 1)
	lamp(ln + 6, 26, 32, -5)
	works_at("sit", -8, 50 + (tables - 1) * 40, -8, 26 + (tables - 1) * 40)
	door = [cx, 0, d - 1, 20, 34]


## The pilgrims' close: an iron stand of candles under a small roof, sand below for what drips, a box for the coin.
func _candle_stand() -> void:
	_begin()
	var tiers := 3 + int(rnd(2) * 1.99)
	var hw := 14 + int(rnd(3) * 2.99) * 4
	bx(-hw - 4, -4, 12, hw + 4, 1, 38, &"slab")
	for x: int in [-hw - 2, hw + 2]:
		pole(x, 14, 44, 1)
		pole(x, 34, 40, 1)
	slope(-hw - 6, hw + 6, 8, 40, 50, 42, roof_g())
	bx(-hw - 2, 44, 13, hw + 2, 46, 15, &"oak")
	bx(-hw - 2, 40, 33, hw + 2, 41, 35, &"oak")
	for x2: int in [-hw - 2, hw + 2]:
		bar(Vector3(x2, 45, 14), Vector3(x2, 41, 34), 1.0)
	for t in tiers:
		var y := 8 + t * 5
		var z := 30 - t * 4
		bx(-hw, y, z, hw, y, z + 2, IRON)
		for e: int in [-hw, hw]:
			bx(e, 2, z + 1, e, y, z + 1, IRON)
		var k := -hw + 2
		while k < hw - 1:
			var tall := int(VoxelVolume.hash3(k, t, sd % 61) * 4.0)
			if tall > 0:                                                    # some have burnt down
				bx(k, y + 1, z + 1, k, y + tall, z + 1, &"linen")
				bx(k, y + tall + 1, z + 1, k, y + tall + 1, z + 1, &"lamp")
			k += 3
	bx(-hw, 2, 26, hw, 3, 34, &"straw")
	for sf in int(rnd(4) * 3.99):                                              # staffs of those who are in the house
		bar(Vector3(-hw - 6 - sf * 3, 0, 24 + sf * 2), Vector3(-hw - 2, 38, 33), 0.6, &"wood")
	bx(hw + 7, -Y0, 26, hw + 9, 13, 30, &"oak")                              # the box
	bx(hw + 5, 14, 24, hw + 11, 19, 32, &"oak")
	bx(hw + 7, 20, 28, hw + 9, 20, 28, IRON)
	works_at("light", 0, 46, 0, 32)
	works_at("give", hw + 8, 44, hw + 8, 30)
	door = [cx, 0, d - 1, 20, 34]


## The post: a gate in a stockade for a place too small for a wall: sharpened trunks, a walk over the gate, both leaves open.
func _stockade_gate() -> void:
	_begin()
	var x1 := w / 2 - 4
	var zc := 26
	var x := 26
	while x <= x1:
		for s: int in [-1, 1]:
			var top := 46 + int(VoxelVolume.hash3(x, s + 3, sd % 77) * 6.0)
			post(cx + s * x, -Y0, zc, top, 2, &"trunk")
			post(cx + s * x, top, zc, top + 3, 1, &"freshoak" if VoxelVolume.hash3(x, s, 9) < 0.3 else &"wood")
			box(cx + s * x, top + 4, zc, cx + s * x, top + 5, zc, &"wood")
		x += 5
	for s2: int in [-1, 1]:
		for y: int in [14, 36]:
			box(mini(cx + s2 * 26, cx + s2 * x1), y, zc + 3, maxi(cx + s2 * 26, cx + s2 * x1), y + 1, zc + 4, &"oak")
		for z: int in [zc - 12, zc]:                                          # the gate's posts carry the walk
			post(cx + s2 * 24, -Y0, z, 58, 2, &"oak")
		box(mini(cx + s2 * 22, cx + s2 * 21), 1, zc + 2, maxi(cx + s2 * 22, cx + s2 * 21), 38, zc + 24, &"plank")      # the leaf, stood open
		for y2: int in [8, 30]:
			box(mini(cx + s2 * 22, cx + s2 * 21), y2, zc + 1, maxi(cx + s2 * 22, cx + s2 * 21), y2 + 1, zc + 25, IRON)
	bx(-27, 46, zc - 14, 27, 47, zc + 2, &"plank")
	for z2: int in [zc - 12, zc]:
		bx(-26, 44, z2 - 1, 26, 45, z2 + 1, &"oak")
	bx(-26, 48, zc + 2, 26, 60, zc + 3, &"wood")                                # the breast before him
	for c in 5:
		for cy in range(57, 61):
			for cw in range(-2, 3):
				for cz2: int in [zc + 2, zc + 3]:
					gone(at(-20 + c * 10 + cw), cy, cz2)
	for l: int in [-5, 5]:                                                    # up to it by a ladder, behind
		bar(Vector3(34 + 14, 0, zc - 8 + l), Vector3(29, 47, zc - 8 + l), 0.8)
	for r in 8:
		var t := (float(r) + 0.6) / 8.4
		var lx := roundi(lerpf(48.0, 29.0, t))
		bx(lx, roundi(47.0 * t), zc - 13, lx, roundi(47.0 * t), zc - 3, &"plank")
	var spears := 3 + int(rnd(3) * 3.0)                                      # spears in their rack
	bx(-58, 18, zc - 8, -34, 19, zc - 7, &"oak")
	for e: int in [-58, -34]:
		pole(e, zc - 8, 20, 1)
	for k in spears:
		bar(Vector3(-55 + k * 4, 0, zc - 4), Vector3(-55 + k * 4, 36, zc - 10), 0.5, &"wood")
		bx(-55 + k * 4, 36, zc - 10, -55 + k * 4, 40, zc - 10, IRON)
	if rnd(4) < 0.5:                                                         # a roof over the watch
		for rx: int in [-24, 24]:
			for rz: int in [zc - 12, zc]:
				bx(rx - 1, 58, rz - 1, rx + 1, 76, rz + 1, &"oak")
		slope(-28, 28, zc - 17, zc + 5, 82, 76, roof_g())
	pole(31, zc + 7, 42, 1)
	lamp(31, zc + 7, 32, 4)
	works_at("gate", 12, zc + 22, 20, zc + 12)
	works_at("watch", 0, zc - 6, 0, zc + 3, 48)
	door = [cx, 0, d - 1, 38, 44]


## The market green on the six days that are none: posts for the stalls in rows, sockets worn round them, a rail or two, one trestle left.
func _stall_posts() -> void:
	_begin()
	var rows := 2 + int(rnd(2) * 1.99)
	for r in rows:
		var z := 14 + r * 40
		for k in 3:
			var x := -46 + k * 34
			if VoxelVolume.hash3(k, r, sd % 53) < 0.14:
				continue
			for p: Vector2i in [Vector2i(x, z), Vector2i(x + 22, z), Vector2i(x, z + 14), Vector2i(x + 22, z + 14)]:
				var hh := 34 if p.y == z else 28
				pole(p.x, p.y, hh, 1)
				tub(p.x, p.y, -2, 0, 1.6, 4.0, &"cobble")
				bx(p.x, hh + 1, p.y, p.x, hh + 1, p.y, IRON)
			if VoxelVolume.hash3(k, r, sd % 59) < 0.55:                          # a rail left on, with its cloth rolled up
				bx(x, 30, z, x + 22, 31, z, &"oak")
				for cx2 in range(x + 2, x + 21):
					for cy in range(28, 31):
						for cz2 in range(z - 1, z + 2):
							if posmod(cx2 - x, 7) == 0:
								put(at(cx2), cy, cz2, &"rope")
							else:
								shade(at(cx2), cy, cz2, &"rug", k + r)
	bx(-22, 11, 34, 10, 12, 42, &"plank")
	for t: int in [-19, 7]:
		for s: int in [-1, 1]:
			bar(Vector3(t, 0, 38 + s * 5), Vector3(t, 10, 38 + s * 2), 0.7)
	works_at("wait", -4, 50, -4, 42)
	door = [cx, 0, d - 1, 20, 34]


## The old town: the first stone: what the place grew round, taller than a man, worn where hands lie on it, with marks of every flood or lord.
func _first_stone() -> void:
	_begin()
	var hh := 40 + int(rnd(2) * 14.0)
	var lean := (rnd(3) - 0.5) * 9.0
	for r in 3:                                                             # three rings of setts, sunk with age
		for a in 40 + r * 14:
			var an := TAU * float(a) / float(40 + r * 14)
			var q := 14.0 + float(r) * 6.0
			if VoxelVolume.hash3(a / 3, r, sd % 43) < 0.86:
				bx(roundi(cos(an) * q) - 1, -3, 32 + roundi(sin(an) * q) - 1, roundi(cos(an) * q) + 1, 0, 32 + roundi(sin(an) * q) + 1, &"cobble")
	for y in range(-Y0, hh):
		var t := clampf(float(y) / float(hh), 0.0, 1.0)
		var rx := 10.0 * (1.0 - 0.35 * t * t)
		var rz := 6.5 * (1.0 - 0.3 * t)
		for iz in range(-9, 10):
			for ix in range(-12, 13):
				var n := (VoxelVolume.fbm(float(ix) * 0.2 + 9.0, float(y) * 0.12, sd, 2) - 0.5) * 0.5
				if Vector2(float(ix) / rx, float(iz) / rz).length() + n < 1.0 - (0.35 if t > 0.9 else 0.0):
					put(at(ix + roundi(lean * t)), y, 32 + iz, &"dstone" if VoxelVolume.hash3(ix / 3, y / 4, iz / 3) < 0.3 else &"stone")
	for m in 4 + int(rnd(4) * 4.0):                                              # the marks, cut in its face and limed
		var my := 8 + m * 4
		for ix2 in range(-3 - m % 2, 4):
			for z in range(44, 26, -1):
				if filled(at(ix2 + roundi(lean * float(my) / float(hh))), my, z):
					put(at(ix2 + roundi(lean * float(my) / float(hh))), my, z, &"whitewash")
					break
	for s in 5:                                                              # what people leave at its foot
		if VoxelVolume.hash3(s, 5, sd % 47) < 0.7:
			tub(-9 + s * 4, 44, 0, 2, 0.0, 1.3, [&"rpaint", &"ochre", &"linen"][s % 3])
	pole(18, 42, 9, 1)
	bx(16, 10, 40, 20, 14, 44, &"oak")                                           # a light in a box before it
	bx(17, 11, 42, 19, 13, 45, &"lamp")
	works_at("touch", 0, 52, 0, 40)
	door = [cx, 0, d - 1, 20, 34]


## A stretch of wall with its gate, for a farm, a garden or a close: hurdle, dry stone, plastered under tiles, or laid stone with an iron gate.
func _yard_gate() -> void:
	_begin()
	var x1 := w / 2 - 3
	var zc := 14
	var hh: int = [15, 20, 32, 34][wealth]
	var arch := wealth > 1 and rnd(2) < 0.6
	var half := 13 + int(rnd(3) * 2.99) * 2
	if wealth == 0:
		hurdle(-x1, zc, -half - 3, zc, hh)
		hurdle(half + 3, zc, x1, zc, hh)
	else:
		for x in range(-x1, x1 + 1):
			if absi(x) <= half + 3:
				continue
			for z in range(zc - 2, zc + 3):
				var top := hh - (int(VoxelVolume.hash3(x / 6, 1, sd % 37) * 3.0) if wealth == 1 else 0)
				for y in range(-6, top + 1):
					if wealth == 2 and y > 4:
						put(at(x), y, z, &"plast")
					else:
						stone(at(x), y, z, &"drystone" if wealth < 3 else &"ashlar", x, 5, 11)
			if wealth > 1:
				for t in 3:
					bx(x, hh + 1 + t, zc - 4 + t, x, hh + 1 + t, zc + 4 - t, &"tile" if wealth == 2 else &"slab")
	for s: int in [-1, 1]:
		var g: StringName = &"oak" if wealth < 2 else &"ashlar"
		bx(s * (half + 3) - 3, -Y0, zc - 3, s * (half + 3) + 3, (hh + 5) if not arch else 44, zc + 3, g)
		if wealth == 3 and not arch:
			tub(s * (half + 3), zc, hh + 6, hh + 11, 0.0, 3.2, &"ashlar")
	if arch:
		for x2 in range(-half - 6, half + 7):
			var yb := 44 + int(sqrt(maxf(float((half + 1) * (half + 1) - x2 * x2), 0.0)) * 0.4)
			bx(x2, yb, zc - 3, x2, 54, zc + 3, &"ashlar")
			for t2 in 4:
				bx(x2, 55 + t2, zc - 6 + t2, x2, 55 + t2, zc + 6 - t2, &"tile")
	for s2: int in [-1, 1]:                                                      # the leaves, open inward
		for z2 in range(zc - half - 1, zc - 2):
			for y2 in range(2, mini(hh, 28)):
				var on := posmod(z2, 4) == 0 or y2 in [4, 5, 14, 15, mini(hh, 28) - 2, mini(hh, 28) - 1]
				if wealth == 3 and on or wealth < 3 and (posmod(z2, 5) != 0 or on) and (wealth > 0 or on):
					bx(s2 * half, y2, z2, s2 * half, y2, z2, IRON if wealth == 3 else &"plank")
	lamp(half + 3, zc + 4, 26, -4)
	bx(half + 3, mini(hh, 26), zc + 3, half + 3, 32, zc + 4, IRON)
	works_at("gate", 0, zc + 12, half, zc)
	door = [cx, 0, d - 1, 24, 34]


## The low quarter: a lean-to of rags and boards against nothing much: poles, patched cloth, a heap to sleep on, a pot over coals.
func _rag_shelter() -> void:
	_begin()
	var x1 := 26 + int(rnd(2) * 2.99) * 4
	for x: int in [-x1, 0, x1]:
		bar(Vector3(x, -Y0, 12), Vector3(x + 2, 20, 13), 1.2, &"wood")
		bar(Vector3(x, -Y0, 42), Vector3(x - 1, 40, 41), 1.2, &"wood")
		bar(Vector3(x + 2, 20, 12), Vector3(x - 1, 40, 42), 1.0, &"wood")
	bar(Vector3(-x1 - 3, 20, 13), Vector3(x1 + 3, 21, 13), 1.0, &"wood")
	bar(Vector3(-x1 - 3, 40, 41), Vector3(x1 + 3, 39, 41), 1.0, &"wood")
	for z in range(9, 47):                                                      # patches, each its own colour, some gone
		for x2 in range(-x1 - 4, x1 + 5):
			var patch := int(VoxelVolume.hash3(floori(float(x2) / 11.0), sd % 29, z / 9) * 7.99)
			if patch == 7 and z > 14 and z < 40:
				continue
			var y := roundi(lerpf(20.0, 42.0, float(z - 9) / 37.0)) + 1
			var g: StringName = [&"canvas", &"trous", &"linen", &"canvas", &"plank", &"belt", &"trous", &"canvas"][patch]
			bx(x2, y - 1, z, x2, y, z, g)
	for b in 8:                                                                 # boards at the back and one side
		if VoxelVolume.hash3(b, 8, sd % 31) < 0.8:
			bx(-x1 + b * (x1 / 4), 0, 10, -x1 + b * (x1 / 4) + 5, 14 + int(VoxelVolume.hash3(b, 2, 3) * 5.0), 10, &"goak")
	bx(-x1 + 3, 0, 16, -x1 + 22, 2, 30, &"straw")
	bx(-x1 + 5, 3, 17, -x1 + 20, 3, 29, &"trous")
	bx(-x1 + 5, 4, 17, -x1 + 9, 5, 22, &"canvas")
	if rnd(3) < 0.5:
		tub(x1 - 7, 22, 0, 9, 0.0, 4.4, &"plank")
	else:
		bx(x1 - 13, 0, 17, x1 - 3, 8, 25, &"plank")
	for a in 8:                                                                 # coals in a ring of stones, a pot on them
		bx(8 + roundi(cos(TAU * a / 8.0) * 5.0), 0, 56 + roundi(sin(TAU * a / 8.0) * 5.0), 9 + roundi(cos(TAU * a / 8.0) * 5.0), 2, 57 + roundi(sin(TAU * a / 8.0) * 5.0), &"cobble")
	tub(8, 56, 0, 1, 0.0, 3.6, &"ember")
	tub(8, 56, 2, 7, 1.6, 3.0, IRON)
	smoke = Vector3i(at(8), 8, 56)
	works_at("cook", 8, 68, 8, 57)
	works_at("sit", -12, 50, -4, 52)
	door = [cx, 0, d - 1, 20, 34]


## The games: a ring for bouts, three rows of benches about it in steps, a gap to come in by, posts with lanterns, a bucket of sand.
func _bout_ring() -> void:
	_begin()
	var zc := 74
	var rows := 2 + int(rnd(2) * 1.99)
	var cut := 0.42 + rnd(3) * 0.2
	for half_a in 720:
		var a := half_a / 2
		var an := deg_to_rad(float(half_a) * 0.5)
		if absf(angle_difference(an, PI * 0.5)) < cut:                              # the way in, at the front
			continue
		for r in rows:
			var y := 6 + r * 6
			for q in 5:
				var px := roundi(cos(an) * (38.0 + r * 11.0 + q))
				var pz := zc + roundi(sin(an) * (38.0 + r * 11.0 + q))
				bx(px, y, pz, px, y + 1, pz, &"plank")
				if posmod(a, 15) < 2 and q in [1, 2, 3]:
					bx(px, -Y0, pz, px, y - 1, pz, &"oak")
	for k in 60:                                                                # the ring itself, stakes and a rope
		var an2 := TAU * float(k) / 60.0
		if absf(angle_difference(an2, PI * 0.5)) < cut:
			continue
		var p := Vector2i(roundi(cos(an2) * 30.0), zc + roundi(sin(an2) * 30.0))
		if k % 5 == 0:
			pole(p.x, p.y, 13, 1)
	for k2 in 240:
		var an3 := TAU * float(k2) / 240.0
		if absf(angle_difference(an3, PI * 0.5)) >= cut:
			bx(roundi(cos(an3) * 30.0), 11, zc + roundi(sin(an3) * 30.0), roundi(cos(an3) * 30.0) + 1, 12, zc + roundi(sin(an3) * 30.0), &"rope")
	var rl := 38.0 + float(rows) * 11.0
	for s: int in [-1, 1]:
		var lx := s * roundi(rl * cos(PI * 0.5 - cut * 0.62))
		pole(lx, zc + 44, 42, 1)
		lamp(lx, zc + 44, 32, -s * 4)
		pole(s * 20, zc - roundi(rl), 46, 1)
		lamp(s * 20, zc - roundi(rl), 38, -s * 4)
	tub(34, zc + 26, 0, 7, 0.0, 4.4, &"plank")
	tub(34, zc + 26, 7, 7, 0.0, 3.4, &"straw")
	works_at("bout", 0, zc - 12, 0, zc - 29)
	works_at("call", 12, zc + 20, 24, zc + 17)
	keeps.append(["man", cx, zc, 20])
	door = [cx, 0, d - 1, 24, 34]


## The foreigners' quarter: a string of paper lamps over the way between two painted masts, no two of one colour beside each other.
func _lamp_string() -> void:
	_begin()
	var x1 := 58
	var hh := 80 + int(rnd(2) * 8.0)
	var zc := 16
	for s: int in [-1, 1]:
		bx(s * x1 - 4, -Y0, zc - 4, s * x1 + 4, 5, zc + 4, &"ashlar")
		for y in range(6, hh + 6):
			bx(s * x1 - 1, y, zc - 1, s * x1 + 1, y, zc + 1, &"rpaint" if posmod(y / 5, 2) == 0 else &"ochre")
		tub(s * x1, zc, hh + 6, hh + 10, 0.0, 2.6, &"ochre")
	var lines := 1 + int(rnd(3) * 1.99)
	var n := 5 + int(rnd(4) * 2.99)
	for l in lines:
		var top := hh - l * 14
		var sag := 7.0 + rnd(5) * 5.0
		for x in range(-x1 + 1, x1):
			var u := float(x) / float(x1)
			var y2 := roundi(float(top) - sag * (1.0 - u * u))
			var y3 := roundi(float(top) - sag * (1.0 - pow(absf(float(x) + signf(float(x))) / float(x1), 2.0)))
			bx(x, mini(y2, y3), zc, x, maxi(y2, y3), zc, &"rope")
		for k in n:
			var xl := roundi(lerpf(-float(x1) + 12.0, float(x1) - 12.0, float(k) / float(n - 1)))
			var ul := float(xl) / float(x1)
			var yl := roundi(float(top) - sag * (1.0 - ul * ul)) - 2
			var g: StringName = [&"rpaint", &"ochre", &"bluewash", &"rosewash"][posmod(k + l * 2 + sd, 4)]
			for q in 7:
				var r: float = [1.4, 2.6, 3.2, 3.2, 3.2, 2.6, 1.4][q]
				tub(xl, zc, yl - q, yl - q, 0.0, r, g if q in [0, 6, 3] else &"lamp")
			bx(xl, yl, zc, xl, yl + 2, zc, &"rope")
	works_at("light", x1 - 10, zc + 8, x1, zc)
	door = [cx, 0, d - 1, 40, 44]


## The crane of a town's quay: a boarded house on a stone foot, a tread wheel at either side of it, its jib out over the water with a bale.
func _harbour_crane() -> void:
	_begin()
	var z0 := 14
	var z1 := 66
	for iz in range(z0, z1 + 1):
		for ix in range(-24, 25):
			var e := mini(24 - absi(ix), mini(iz - z0, z1 - iz))
			if e < 6:
				for y in range(-8, 34):
					stone(at(ix), y, iz, &"ashlar" if e == 0 and (y > 29 or maxi(24 - absi(ix), mini(iz - z0, z1 - iz)) < 8) else &"drystone", ix + iz, 6, 11)
			else:
				put(at(ix), 33, iz, &"plank")
	for y0 in range(0, 30):                                              # its door, shut
		bx(-7, y0, z1 + 1, 7, y0, z1 + 1, &"doak" if posmod(y0, 12) == 3 else &"plank")
	bx(-26, 34, z0 - 2, 26, 35, z1 + 2, &"goak")                         # its floor lies on the foot and carries the walls
	for y in range(34, 96):                                              # the house that turns, a little wider than its foot
		for iz2 in range(z0 - 2, z1 + 3):
			for ix2 in range(-26, 27):
				var rim := absi(ix2) == 26 or iz2 == z0 - 2 or iz2 == z1 + 2
				if not rim:
					continue
				var beam := y < 37 or y > 92 or absi(ix2) > 23 and (iz2 < z0 + 1 or iz2 > z1 - 1) or y in [62, 63]
				var along := iz2 if absi(ix2) == 26 else ix2
				if beam:
					put(at(ix2), y, iz2, &"goak")
				else:
					shade(at(ix2), y, iz2, &"plank", posmod(along / 5, 4))
	_gable(cx - 27, z0 - 3, cx + 27, z1 + 3, 95, 126, 6, &"shingle", false)
	for s: int in [-1, 1]:                                               # the wheels men walk in
		for a in 120:
			var v := Vector2.from_angle(TAU * float(a) / 120.0)
			for r: int in [21, 22, 23]:
				for x: int in range(29, 38):
					if r < 23 or x in [29, 37] or posmod(a, 6) == 0:
						put(at(s * x), 62 + roundi(v.y * r), 40 + roundi(v.x * r), &"goak" if x in [29, 37] else &"plank")
		for k in 8:
			var u := Vector2.from_angle(TAU * float(k) / 8.0)
			bar(Vector3(s * 38, 62, 40), Vector3(s * 38, 62.0 + u.y * 21.0, 40.0 + u.x * 21.0), 0.8, &"oak")
		bx(s * 27, 60, 38, s * 40, 64, 42, &"goak")
	for j: int in [-5, 5]:                                               # the jib and what holds it
		bar(Vector3(j, 84, z1 - 6), Vector3(j * 0.4, 158, 148), 2.2, &"goak")
		bar(Vector3(j, 70, z1 + 2), Vector3(j * 0.7, 116, 104), 1.4, &"oak")
	for t in 5:
		var q := 0.25 + float(t) * 0.15
		bx(-4, int(84.0 + 74.0 * q), int(60.0 + 88.0 * q), 4, int(86.0 + 74.0 * q), int(61.0 + 88.0 * q), &"oak")
	bx(-4, 154, 144, 4, 162, 152, IRON)
	bar(Vector3(0, 120, 34), Vector3(0, 160, 146), 0.6, &"rope")
	var yb := 34 + int(rnd(3) * 50.0)
	bx(0, yb + 10, 149, 0, 156, 149, &"rope")
	for c: int in [-9, 9]:
		bar(Vector3(c, yb + 11, 149), Vector3(0, yb + 20, 149), 0.5, &"rope")
	bx(-9, yb, 142, 9, yb + 10, 156, &"linen")
	for w0: int in [-5, 5]:
		bx(w0, yb - 1, 141, w0, yb + 11, 157, &"rope")
	tub(0, 96, 0, 15, 0.0, 4.6, &"goak")                                # the capstan its rope is held by, two bars through its head
	bx(-9, 12, 95, 9, 13, 97, &"oak")
	bx(-1, 12, 87, 1, 13, 105, &"oak")
	works_at("crane", 0, 82, 0, 96)
	pole(-30, 84, 50, 2, &"goak")
	lamp(-30, 84, 42, 6)
	for c2 in 2 + int(rnd(5) * 3.0):                                     # what came off the last boat
		var xc := 18 + 9 * (c2 % 2) + int(rnd(20 + c2) * 4.0)
		var zc := 84 + 15 * (c2 / 2) + int(rnd(30 + c2) * 4.0)
		if rnd(40 + c2) < 0.5:
			tub(xc, zc, 0, 13, 0.0, 4.2, &"plank")
		else:
			bx(xc - 4, 0, zc - 4, xc + 3, 6 + int(rnd(50 + c2) * 6.0), zc + 4, &"linen" if rnd(60 + c2) < 0.4 else &"plank")


## Where nets are dried and mended: black boards over an open floor, the nets hung from its beams, a door in the gable and a tackle over it.
func _net_loft() -> void:
	_begin()
	for x: int in [-34, 0, 34]:
		for z: int in [12, 44, 76]:
			pole(x, z, 42, 3, &"goak")
			for s: int in [-1, 1]:
				if absi(x + s * 9) < 34:
					bar(Vector3(x, 30, z), Vector3(x + s * 9, 41, z), 1.2, &"oak")
	bx(-36, 41, 9, 36, 44, 79, &"plank")
	for y in range(45, 78):
		for iz in range(9, 80):
			for ix in range(-36, 37):
				if absi(ix) == 36 or iz == 9 or iz == 79:
					shade(at(ix), y, iz, &"doak", posmod((iz if absi(ix) == 36 else ix) / 5, 3))
	for iz2 in range(9, 80):
		for ix2 in range(-36, 37):
			if (iz2 == 9 or iz2 == 79):
				bx(ix2, 78, iz2, ix2, 78 + int(float(36 - absi(ix2)) * 1.05), iz2, &"doak")
	_gable(cx - 37, 6, cx + 37, 82, 77, 116, 6, roof_g(), false)
	bx(-9, 50, 80, 9, 76, 80, &"plank")
	bx(-10, 49, 80, -10, 78, 80, &"goak")
	bx(10, 49, 80, 10, 78, 80, &"goak")
	bx(-2, 98, 78, 2, 101, 96, &"goak")
	bx(0, 58, 94, 0, 97, 94, &"rope")
	for z3: int in [28, 60]:                                             # the nets, in long bights
		for ix3 in range(-32, 33):
			if z3 == 60 and ix3 > 32 - int(rnd(7) * 5.0) * 9:                 # drawn aside as far as the last mender left it
				continue
			var sag := int(10.0 * absf(sin(float(ix3) * 0.098)))
			for y3 in range(16 + sag, 41):
				if posmod(ix3, 4) == 0 or posmod(y3, 4) == 0:
					put(at(ix3), y3, z3, &"rope")
			if posmod(ix3, 9) == 0:
				bx(ix3, 15 + sag, z3 - 1, ix3 + 1, 16 + sag, z3 + 1, &"freshoak")
	for k in 2 + int(rnd(8) * 3.0):
		tub(-24 + k * 14 + int(rnd(9 + k) * 5.0), 69 + int(rnd(14 + k) * 5.0), 0, 11, 0.0, 6.0, &"plank")
	lamp(34, 79, 30, -6)
	works_at("nets", 12, 45, 12, 28)
