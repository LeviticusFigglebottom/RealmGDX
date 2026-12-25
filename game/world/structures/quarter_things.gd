class_name QuarterThings
extends CultureHalls
## The working things of a quarter, second lot (docs/cloud/dg/THINGS.md; CT's `wants` in lands/quarters.json): what one sees from the road and
## knows the place by, and what somebody works at.
##   saw yard       saw_pit, board_shed               landing     ferry_stage, smokehouse
##   farmyard       goose_house, midden               fold        shearing_floor, dye_vats (the works have them too)
##   forges         slag_heap, shoeing_frame          mill        sack_hoist
##   posting yard   road_bar, shoeing_frame           orchard     fruit_press
##   market         weigh_house                       great pens  great_pens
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
