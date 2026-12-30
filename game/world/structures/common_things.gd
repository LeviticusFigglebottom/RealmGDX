class_name CommonThings
extends QuarterThings
## What stands on the common ground of a village and a town, each for a reason (docs/cloud/dg/COMMON_GROUND.md; the rules as data:
## data/themes/<theme>/lands/common_things.json, read by CommonRules): what it is for, beside what, how much room, how many at most.
##   village   village_cross, well_house, wash_stage, stray_pound, village_stocks, bench_tree, notice_post, bier_house
##   burners   charcoal_clamp
##   town      conduit_house, arcade, weigh_beam, guild_boards, corner_stone, wall_lamp, toll_court, old_steps, terrace_garden, gutter_mouth
## The oven with its shelter is `common_oven` (CultureHalls).
## The contract of QuarterThings; besides, meta.smoke says where smoke rises, [] where nothing burns.

const RISE := 24                       # old_steps: so much higher is the ground behind it (1.5 m)
const TRADES := {                      # a trade's sign, 9 wide
	"shoe": [" ooo ooo ", "oo     oo", "o       o", "o       o", "oo     oo", " oo   oo "],
	"key": [" ooo     ", "o   o    ", "o   ooooo", "o   o o o", " ooo     "],
	"loaf": ["  ooooo  ", " o o o o ", "ooooooooo", "ooooooooo", " ooooooo "],
	"boot": ["  oooo   ", "  oooo   ", "  oooo   ", "  ooooo  ", "  ooooooo", "  ooooooo"],
	"shears": ["o       o", " o     o ", "  oo oo  ", "    o    ", "  oo oo  ", " o o o o ", "  o   o  "],
	"fish": ["         ", "  oooo  o", " oooooooo", "oo ooooo ", " oooooooo", "  oooo  o"],
	"jug": ["  ooo    ", "   oo oo ", "  oooo  o", " oooooo o", " oooooooo", "  oooo   "],
	"axe": ["oooo     ", "oooooo   ", "oooooo   ", "oooo o   ", "     o   ", "     o   ", "     o   "],
}


## The masonry a purse pays for.
func mason() -> StringName:
	return [&"drystone", &"cobble", &"ashlar", &"ashlar"][wealth]


## Laid stone from (x0, z0) to (x1, z1).
func wall(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName, ch := 5, bl := 10) -> void:
	for z in range(mini(z0, z1), maxi(z0, z1) + 1):
		for x in range(mini(at(x0), at(x1)), maxi(at(x0), at(x1)) + 1):
			for y in range(y0, y1 + 1):
				stone(x, y, z, g, x + z, ch, bl)


## A floor of slabs, its top level with the ground's.
func flags(x0: int, z0: int, x1: int, z1: int, g: StringName = &"slab") -> void:
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var jz := posmod(z, 9) == 0
			var jx := posmod(x + (z / 9) * 5, 12) == 0
			shade(at(x), 0, z, g, 3 if jz or jx else int(VoxelVolume.hash3((x + (z / 9) * 5) / 12, 1, z / 9) * 2.99))
			put(at(x), -1, z, &"found")


## Eight-sided distance from the middle of a stepped base.
static func eight(x: int, z: int) -> float:
	return maxf(maxf(absf(x), absf(z)), float(absi(x) + absi(z)) * 0.7072)


func stack(x: int, y0: int, y1: int, z: int, g: StringName) -> void:
	for y in range(y0, y1 + 1):
		put(x, y, z, g)


func sheet(x: int, y: int, z: int, ww: int, hh: int, g: StringName = &"linen") -> void:       # a paper nailed up, along x
	bx(x, y, z, x + ww - 1, y + hh - 1, z, g)
	for l in range(1, hh - 1, 2):
		bx(x + 1, y + l, z, x + ww - 2 - (l * 3) % 3, y + l, z, &"soot")


func bush(x: int, y: int, z: int, r: float, g: StringName = &"leaf") -> void:
	var n := int(ceil(r))
	for a in range(-n, n + 1):
		for b in range(-n, n + 1):
			for c in range(-n, n + 1):
				if Vector3(a, b, c).length() <= r - 0.9 + VoxelVolume.hash3(x + a, y + b, z + c) * 1.2 and x + side * a > -cx + 1 and at(x + a) > 0 and at(x + a) < w - 1 and z + c > 0 and z + c < d - 1 and y + b >= 0:
					put(at(x + a), y + b, z + c, g)


func bench(x0: int, z0: int, x1: int, z1: int) -> void:
	bx(x0, 6, z0, x1, 7, z1, &"plank")
	for p: Vector2i in [Vector2i(x0, z0), Vector2i(x1, z0), Vector2i(x0, z1), Vector2i(x1, z1)]:
		bx(p.x, -4, p.y, p.x, 5, p.y, &"oak")


# ------------------------------------------------------------------ the village

## Where bargains are sworn: steps worn by those who sat on them, a shaft, a head by the seed, a lantern on its arm.
func _village_cross() -> void:
	_begin()
	var n := 3 + int(rnd(2) * 1.99)
	var round_ := rnd(3) < 0.5
	var g := mason()
	for k in n:
		var r := float(18 + (n - 1 - k) * 7)
		for z in range(-int(r), int(r) + 1):
			for x in range(-int(r), int(r) + 1):
				if (eight(x, z) if round_ else maxf(absf(x), absf(z))) > r:
					continue
				var worn := 1 if k > 0 and VoxelVolume.fbm(float(x) * 0.11, float(z) * 0.11, sd + k, 2) > 0.62 and maxf(absf(x), absf(z)) > r - 3.0 else 0
				for y in range(-4 if k == 0 else k * 2, k * 2 + 2 - worn):
					stone(cx + x, y, cz + z, g, x + z, 2, 11)
	var y0 := n * 2
	bx(-9, y0, cz - 9, 9, y0 + 9, cz + 9, g)
	bx(-7, y0 + 10, cz - 7, 7, y0 + 11, cz + 7, &"slab")
	var tall := 62 + int(rnd(4) * 14.0)
	var top := y0 + tall
	for y in range(y0 + 12, top + 1):
		for z in range(-3, 4):
			for x in range(-3, 4):
				if absi(x) + absi(z) < 6 or y < y0 + 18:
					put(cx + x, y, cz + z, (&"oak" if wealth == 0 else g))
	var head := int(rnd(5) * 2.99)
	if head == 0:                                                     # arms, a ring about them
		bx(-13, top - 9, cz - 2, 13, top - 5, cz + 2, &"oak" if wealth == 0 else g)
		for a in range(-10, 11):
			for b in range(-10, 11):
				var q := sqrt(float(a * a + b * b))
				if q > 7.4 and q < 10.2:
					put(cx + a, top - 7 + b, cz, &"oak" if wealth == 0 else g)
		bx(-2, top + 1, cz - 2, 2, top + 5, cz + 2, &"oak" if wealth == 0 else g)
	elif head == 1:                                                   # a little house for a saint, or whoever they hold to
		bx(-8, top - 4, cz - 8, 8, top - 2, cz + 8, g)
		for c: Vector2i in [Vector2i(-7, -7), Vector2i(7, -7), Vector2i(-7, 7), Vector2i(7, 7)]:
			bx(c.x, top - 1, cz + c.y, c.x, top + 11, cz + c.y, &"oak")
		bx(-6, top - 1, cz - 6, 6, top + 11, cz - 6, &"whitewash")
		bx(-2, top - 1, cz - 2, 2, top + 6, cz + 1, &"ochre")
		for r2 in 10:
			bx(-10 + r2, top + 12 + r2, cz - 10 + r2, 10 - r2, top + 12 + r2, cz + 10 - r2, &"shingle" if wealth < 2 else &"slate")
	else:                                                             # a ball, a vane
		tub(0, cz, top + 1, top + 2, 0.0, 5.0, g)
		for b2 in range(-4, 5):
			tub(0, cz, top + 6 + b2, top + 6 + b2, 0.0, sqrt(maxf(18.0 - b2 * b2, 0.0)), g if wealth < 3 else &"ochre")
		bx(0, top + 11, cz, 0, top + 16, cz, IRON)
		bx(-4, top + 14, cz, 7, top + 16, cz, IRON)
	var yl := y0 + 44
	bx(3, yl + 6, cz, 11, yl + 6, cz, IRON)
	lamp(8, cz, yl, 4)
	works_at("cry", 0, cz + 14, 0, cz + 4, (n - 1) * 2 + 2)
	works_at("swear", -(18 + (n - 1) * 7 + 3), cz, -20, cz)
	door = [cx, 0, d - 1, 24, 34]


## The well under its own roof: a ring of stone, the wheel or the windlass, a stone to set the pail on, flags that carry off what is spilt.
func _well_house() -> void:
	_begin()
	flags(-30, 12, 30, 72)
	var g := mason()
	tub(0, 40, -Y0, 13, 11.0, 16.0, g)
	drum(cx, 40, 0, 13, 11.0, 16.4, g, true)
	drum(cx, 40, 14, 15, 10.6, 17.4, &"slab")
	drum(cx, 40, -Y0, -6, 0.0, 11.0, &"tunic")
	for y in range(-5, 14):
		for a in range(-10, 11):
			for b in range(-10, 11):
				if a * a + b * b <= 108:
					gone(cx + a, y, 40 + b)
	var eave := 50 + int(rnd(2) * 5.0)
	var hip := rnd(3) < 0.5
	if hip:
		for x: int in [-26, 26]:
			for z: int in [16, 64]:
				pole(x, z, eave + 1, 2)
		for z2: int in [16, 64]:
			bx(-26, eave, z2 - 1, 26, eave + 5, z2 + 1, &"oak")
		for x2: int in [-26, 26]:
			bx(x2 - 1, eave, 16, x2 + 1, eave + 5, 64, &"oak")
		for k in 33:
			for z3 in range(9 + k, 72 - k):
				for x3 in range(-33 + k, 34 - k):
					if mini(mini(z3 - 9 - k, 71 - k - z3), mini(x3 + 33 - k, 33 - k - x3)) < 3:
						shade(at(x3), eave + 1 + k * 3 / 4, z3, roof_g(), (k / 4) % 3)
						shade(at(x3), eave + 2 + k * 3 / 4, z3, roof_g(), (k / 4) % 3)
		bx(-4, eave + 24, 36, 4, eave + 27, 44, &"oak")
	else:
		canopy(-26, 16, 26, 64, eave, eave + 26)
	bx(-26, 34, 39, 26, 36, 41, &"oak")                                 # the windlass between the posts
	for s: int in [-26, 26]:
		bx(s, 34, 16, s, 36, 64, &"oak")
	if rnd(4) < 0.5:
		drum(cx, 40, 34, 36, 0.0, 0.0, &"rope")
		bx(-7, 32, 37, 7, 38, 43, &"oak")
		bx(27, 35, 40, 30, 35, 40, IRON)
		bx(30, 28, 40, 30, 35, 40, IRON)
	else:                                                            # a wheel and two pails
		for a2 in range(-8, 9):
			for b2 in range(-8, 9):
				var q := a2 * a2 + b2 * b2
				if q <= 66 and (q > 44 or a2 == 0 or b2 == 0):
					put(cx + a2, 35 + b2, 40, &"oak")
	bx(0, 24, 40, 0, 33, 40, &"rope")
	tub(0, 40, 17, 23, 0.0, 4.2, &"plank")
	tub(0, 40, 21, 21, 3.4, 4.4, IRON)
	bx(-28, 0, 26, -20, 9, 38, &"cobble")                             # where the pail is set down
	bx(-28, 10, 26, -20, 10, 38, &"slab")
	if rnd(5) < 0.6:
		tub(-24, 32, 11, 17, 0.0, 3.8, &"plank")
	for z4 in range(56, 80):                                          # the runnel to the front
		put(at(18), 0, z4, &"tunic")
		put(at(17), 0, z4, &"cobble")
		put(at(19), 0, z4, &"cobble")
	lamp(26, 64, 34, 5)
	works_at("draw", 0, 62, 0, 50, 1)
	works_at("wait", -20, 50, -23, 36, 1)
	door = [cx, 0, d - 1, 24, 34]


## Where the linen is beaten: a floor of slabs at the bank with sloped stones to the water (its back), a copper over its fire, lines.
func _wash_stage() -> void:
	_begin()
	flags(-48, 14, 48, 50)
	var n := 3 + int(rnd(2) * 2.99)
	var step := 88 / n
	for k in n:                                                        # a stone for each, a box to kneel in
		var x := -44 + step / 2 + k * step
		for z in range(4, 15):
			bx(x - 8, -Y0, z, x + 8, 1 + (z - 3) / 3, z, &"slab" if posmod(z, 3) != 0 else &"found")
		bx(x - 8, 1, 14, x + 8, 5, 15, &"slab")
		if VoxelVolume.hash3(k, 3, sd % 67) < 0.6:
			bx(x - 5, 1, 19, x + 5, 1, 27, &"plank")
			bx(x - 5, 2, 19, x + 5, 5, 19, &"plank")
			for e: int in [-5, 5]:
				bx(x + e, 2, 19, x + e, 4, 27, &"plank")
		if VoxelVolume.hash3(k, 4, sd % 67) < 0.6:
			bx(x - 5, 6, 13, x + 3, 7, 15, [&"linen", &"rosewash", &"bluewash"][k % 3])
	tub(42, 40, 0, 8, 6.6, 10.0, &"brick")                              # the copper
	tub(42, 40, 0, 1, 0.0, 7.0, &"ember")
	for f in range(-3, 4):
		for y in range(1, 6):
			for z2 in range(46, 52):
				gone(at(42 + f), y, z2)
		put(at(42 + f), 1, 47, &"ember")
		put(at(42 + f), 2, 46, &"ember")
	tub(42, 40, 9, 14, 7.0, 9.4, IRON)
	tub(42, 40, 9, 12, 0.0, 7.0, &"bluewash")
	smoke = Vector3i(at(42), 15, 40)
	var y1 := 36                                                       # the lines, toward the land
	var rows := 1 + int(rnd(3) * 1.99)
	for r in rows:
		var z3 := 62 + r * 14
		for x2: int in [-50, 22]:
			pole(x2, z3, y1, 1)
			bx(x2 - 3, y1, z3, x2 + 3, y1, z3, &"oak")
		bx(-50, y1 - 1, z3, 22, y1 - 1, z3, &"rope")
		var u := -46
		var c := int(rnd(4) * 3.0) + r
		while u < 14:
			var ww := 7 + int(VoxelVolume.hash3(u, r, sd % 71) * 9.0)
			if VoxelVolume.hash3(u, r, sd % 73) < 0.8:
				bx(u, 14 + int(VoxelVolume.hash3(u, 5, sd % 71) * 12.0), z3, mini(u + ww, 20), y1 - 2, z3, [&"linen", &"whitewash", &"rosewash", &"linen", &"bluewash"][c % 5])
			u += ww + 3
			c += 1
	basket(28, 26, &"linen")
	basket(-30, 56, &"linen")
	pole(52, 52, 38, 1)
	lamp(52, 52, 30, -4)
	works_at("wash", -44 + step / 2, 34, -44 + step / 2, 14, 1)
	works_at("wash", -44 + step / 2 + step * (n - 2), 34, -44 + step / 2 + step * (n - 2), 14, 1)
	works_at("hang", 30, 62, 20, 62)
	works_at("copper", 25, 40, 36, 40, 1)  # theme-lint: ok (a wash kettle, a place of work's id)
	door = [cx, 0, d - 1, 22, 34]


## Where strayed beasts wait for their owner and his penny: a wall no ox looks over, a gate with a lock, water, the pinder's slate.
func _stray_pound() -> void:
	_begin()
	var ring := rnd(2) < 0.5
	var x1 := 45 + int(rnd(6) * 10.0)
	var z0 := 6
	var z1 := 100
	var g: StringName = [&"drystone", &"drystone", &"cobble", &"brick"][wealth]
	var zc := (z0 + z1) / 2
	for z in range(z0, z1 + 1):
		for x in range(-x1, x1 + 1):
			var inw := mini(x1 - absi(x), mini(z - z0, z1 - z))
			if ring:
				inw = int(1.0 * (48.0 - Vector2(float(x) * 47.0 / float(x1), z - zc).length()))
			if inw < 0 or inw >= 6 or (absi(x) <= 13 and z > zc):
				continue
			var top := 20 - int(VoxelVolume.hash3(x / 6, 2, z / 6) * 3.0)
			for y in range(-6, top + 1):
				stone(at(x), y, z, g, x + z, 5, 11)
			if inw in [1, 2, 3, 4]:
				put(at(x), top + 1, z, &"slab" if wealth > 1 else g)
	var zg := z1 - 3
	for s: int in [-15, 15]:                                            # the gate, half open
		pole(s, zg, 28, 2)
	for y2: int in [4, 10, 16, 21]:
		bar(Vector3(13, y2, zg), Vector3(15, y2, zg - 26), 0.9)
	bar(Vector3(13, 4, zg - 1), Vector3(15, 21, zg - 25), 0.8)
	bx(15, 2, zg - 26, 16, 23, zg - 25, &"oak")
	bx(-13, 12, zg, -12, 15, zg + 2, IRON)
	var tx := 28
	bx(-tx - 9, 0, 26, -tx + 9, 8, 38, &"oak")                            # water, hay in a rack
	bx(-tx - 7, 7, 28, -tx + 7, 8, 36, &"tunic")
	for a in range(-7, 8):
		for b in range(28, 37):
			gone(at(-tx + a), 8, b)
	for p: int in [12, 36]:
		pole(p, 20, 24, 1)
	for r in 9:
		bar(Vector3(12 + r * 3, 10, 21), Vector3(12 + r * 3, 22, 27), 0.5)
	bx(12, 11, 21, 36, 17, 23, &"hay")
	pole(-24, z1 + 5, 36, 1)                                              # the slate, whose they are
	bx(-31, 22, z1 + 6, -17, 32, z1 + 6, &"oak")
	bx(-30, 23, z1 + 7, -18, 31, z1 + 7, &"slate")
	for t in 2 + int(rnd(3) * 3.99):
		bx(-28 + (t % 3) * 4, 29 - (t / 3) * 4, z1 + 8, -28 + (t % 3) * 4, 30 - (t / 3) * 4, z1 + 8, &"whitewash")
	pole(20, z1 + 5, 34, 1)
	lamp(20, z1 + 5, 27, 4)
	works_at("pinder", -20, z1 + 16, -24, z1 + 7)
	works_at("water", -tx + 2, 50, -tx, 36)
	keeps.append(["cattle", at(2), 58, 16])
	door = [cx, 0, d - 1, 24, 34]


## Where a scold or a thief sits till evening: a low stage, the board with its holes, a bench behind it, a post with a ring; in sight of all.
func _village_stocks() -> void:
	_begin()
	var g := mason()
	bx(-28, -4, 10, 28, 1, 44, g)
	for z in range(10, 45):
		for x in range(-28, 29):
			shade(at(x), 1, z, &"plank" if wealth < 2 else &"slab", posmod(z / 5, 3))
	var pair := rnd(2) < 0.5
	var x0 := -22
	var x1 := 6 if not pair else 18
	for p: int in [x0, x1]:
		bx(p, -4, 26, p + 2, 21, 29, &"oak")
	bx(x0 + 3, 4, 27, x1 - 1, 17, 28, &"goak")
	bx(x0 + 3, 11, 27, x1 - 1, 11, 28, &"doak")
	var holes := 2 if not pair else 4
	for h2 in holes:
		var hx := x0 + 8 + h2 * ((x1 - x0 - 10) / maxi(holes - 1, 1))
		for a in range(-1, 2):
			for b in range(-1, 2):
				for z2 in [27, 28]:
					if absi(a) + absi(b) < 3:
						gone(at(hx + a), 11 + b, z2)
	bx(x1 - 1, 9, 29, x1 + 3, 13, 30, IRON)
	bx(x0 + 2, 6, 13, x1, 8, 18, &"plank")
	for l: int in [x0 + 3, x1 - 2]:
		bx(l, 2, 14, l + 1, 5, 17, &"oak")
	if rnd(3) < 0.6:                                                     # the post
		var px := 24 if pair else 17
		bx(px - 2, -Y0, 26, px + 2, 46, 30, &"oak")
		bx(px - 3, 47, 25, px + 3, 48, 31, &"doak")
		bx(px - 1, 34, 31, px + 1, 36, 31, IRON)
		bx(px, 26, 32, px, 34, 32, IRON)
	else:                                                                # what he has done, on a board
		pole(20, 30, 40, 1)
		bx(13, 28, 31, 27, 38, 31, &"plank")
		sheet(16, 29, 32, 9, 8)
	bx(-6, 0, 45, 6, 0, 50, g)
	for t in int(rnd(4) * 4.99):                                          # what was thrown
		bush(-20 + t * 9, 2, 38 + t % 2 * 3, 1.8, &"leaf" if t % 2 == 0 else &"rosewash")
	pole(-30, 47, 40, 1)
	lamp(-30, 47, 32, 4)
	works_at("sit", (x0 + x1) / 2 + 1, 36, (x0 + x1) / 2 + 1, 27, 2)
	works_at("jeer", 8, 56, 4, 45)
	door = [cx, 0, d - 1, 22, 34]


## The tree the place grew round: a bench about its foot, a lantern in its lowest bough. Its crown is over a rider's head.
func _bench_tree() -> void:
	_begin()
	var gold := rnd(2) < 0.25
	var g: StringName = &"autumn" if gold else &"leaf"
	var tall := 60 + int(rnd(3) * 16.0)
	for y in range(-Y0, tall + 20):
		var t := clampf(float(y) / float(tall), 0.0, 1.0)
		var r := lerpf(10.5, 5.0, sqrt(t)) + (4.0 * pow(maxf(1.0 - float(y) / 9.0, 0.0), 2.0) if y >= 0 else 4.0)
		var ox := sin(t * 2.2 + rnd(4) * 6.0) * 4.0 * t
		for a in range(-16, 17):
			for b in range(-16, 17):
				var an := atan2(float(b), float(a))
				if Vector2(a, b).length() <= r + sin(an * 5.0 + rnd(5) * 6.0) * 1.2:
					put(cx + a + int(ox), y, cz + b, &"bark")
	var lobes := 7 + int(rnd(6) * 3.0)
	for k in lobes:                                                       # boughs, and a lobe of leaves at each one's end
		var an2 := TAU * (float(k) + 0.5 * rnd(20 + k)) / float(lobes)
		var out := 30.0 + rnd(40 + k) * 9.0
		var up := float(tall) + 12.0 + rnd(60 + k) * 18.0
		var e := Vector3(cx + cos(an2) * out, up, cz + sin(an2) * out)
		rod(Vector3(cx, tall - 14, cz), e, 2.6, &"bark")
		_crown(e, Vector3(25, 17, 25), g, k)
	_crown(Vector3(cx, tall + 34, cz), Vector3(34, 27, 34), g, 99)
	var r0 := 19                                                          # the bench, eight-sided, open to one side or whole
	var gap := int(rnd(7) * 7.99)
	for z in range(-r0 - 7, r0 + 8):
		for x in range(-r0 - 7, r0 + 8):
			var q := eight(x, z)
			var sec := posmod(roundi(atan2(float(z), float(x)) / (TAU / 8.0)), 8)
			if q < r0 or q > r0 + 6 or (sec == gap and sec != 2):
				continue
			put(cx + x, 7, cz + z, &"plank")
			put(cx + x, 6, cz + z, &"oak")
			if posmod(roundi(atan2(float(z), float(x)) / (TAU / 16.0)), 2) == 1 and q > r0 + 1.4 and q < r0 + 4.6:
				for y3 in range(-4, 6):
					put(cx + x, y3, cz + z, &"oak")
	var lx := 24                                                          # the lantern on its chain, off the way of heads
	var hung := tall + 2
	while hung < h - 1 and not filled(at(lx), hung, cz + 12):
		hung += 1
	for y4 in range(42, hung + 1):
		put(at(lx), y4, cz + 12, IRON)
	bx(lx - 2, 36, cz + 10, lx + 2, 40, cz + 14, &"lamp")
	bx(lx - 2, 41, cz + 10, lx + 2, 41, cz + 14, IRON)
	bx(lx - 2, 35, cz + 10, lx + 2, 35, cz + 14, IRON)
	works_at("sit", 0, cz + r0 + 13, 0, cz + r0 + 4)
	works_at("sit", -(r0 + 13), cz, -(r0 + 4), cz)
	door = [cx, 0, d - 1, 24, 34]


func _crown(c: Vector3, r: Vector3, g: StringName, k: int) -> void:
	for y in range(int(c.y - r.y), int(c.y + r.y) + 1):
		for z in range(maxi(int(c.z - r.z), 1), mini(int(c.z + r.z) + 1, d - 1)):
			for x in range(maxi(int(c.x - r.x), 1), mini(int(c.x + r.x) + 1, w - 1)):
				var q := ((Vector3(x, y, z) - c) / r).length()
				if q > 1.0 or q < 0.72 or y + 1 >= h:
					continue
				if q > 0.8 + 0.4 * VoxelVolume.fbm(float(x) * 0.17, float(z) * 0.17 + float(y) * 0.13, sd + k, 2):
					continue
				if not filled(x, y, z):
					put(x, y, z, g)


## The village's word: one stout post, boards on two sides under a small roof, a bell to call by, a stone to stand on when it is read out.
func _notice_post() -> void:
	_begin()
	bx(-2, -Y0, 14, 2, 56, 18, &"oak")
	bx(-6, 0, 10, 6, 2, 22, &"cobble")
	var lw := 13 + int(rnd(2) * 6.0)
	var two := rnd(3) < 0.5
	bx(-lw, 22, 19, lw, 44, 20, &"plank")
	bx(-lw - 1, 21, 19, lw + 1, 21, 20, &"oak")
	bx(-lw - 1, 45, 19, lw + 1, 46, 20, &"oak")
	if two:
		bx(-lw + 3, 24, 11, lw - 3, 42, 12, &"plank")
		bx(-lw + 3, 32, 12, -3, 34, 19, &"oak")
		bx(3, 32, 12, lw - 3, 34, 19, &"oak")
	bx(-1, 47, 11, 1, 49, 21, &"oak")
	for q in 9:
		for s: int in [-1, 1]:
			bx(-lw - 4, 57 - q, 16 + s * q, lw + 4, 58 - q, 16 + s * q, roof_g())
	bx(-lw, 47, 16, lw, 50, 16, &"oak")
	var n := 3 + int(rnd(4) * 4.99)
	for k in n:
		var ww := 5 + int(VoxelVolume.hash3(k, 1, sd % 79) * 3.0)
		sheet(clampi(-lw + 1 + (k % 4) * 8, -lw, lw - ww + 1), 24 + (k / 4) * 10, 21, ww, 7 + k % 2, [&"linen", &"canvas", &"whitewash"][k % 3])
	bx(-1, 25, 22, 0, 26, 22, &"rpaint")
	var bs := lw + 3                                                       # the bell
	bx(0, 52, 16, bs + 3, 53, 16, &"oak")
	for y in 6:
		tub(bs, 16, 44 + y, 44 + y, 0.0, 3.4 - float(y) * 0.35, &"ochre")
	bx(bs, 50, 16, bs, 52, 16, IRON)
	bx(bs, 34, 16, bs, 43, 16, &"rope")
	bx(-lw - 5, 0, 27, -lw + 7, 1, 37, &"slab")                               # the stone
	lamp(-3, 22, 48, -5)
	bx(-3, 48, 20, -3, 53, 22, IRON)
	works_at("read", 2, 34, 0, 20)
	works_at("cry", -lw + 1, 32, 0, 20, 2)
	door = [cx, 0, d - 1, 22, 34]


## Where a dead man lies his last night: a small house open to the front, the bier on its trestles, candles, a bench for who watches.
func _bier_house() -> void:
	_begin()
	var x1 := 32
	var z0 := 12
	var z1 := 66
	var g: StringName = [&"daub", &"drystone", &"cobble", &"ashlar"][wealth]
	var eave := 40
	var ridge := 66 + int(rnd(2) * 8.0)
	bx(-x1, -4, z0, x1, -1, z1, &"found")
	for z in range(z0, z1 + 1):
		for x in range(-x1, x1 + 1):
			shade(at(x), 0, z, &"slab", int(VoxelVolume.hash3(x / 11, 1, z / 9) * 2.99))
	for z2 in range(z0, z1 + 1):
		for x2 in range(-x1, x1 + 1):
			var back := z2 - z0 < 4
			var flank := x1 - absi(x2) < 4
			if not back and not flank:
				continue
			var top := _under(cx - x1, z0, cx + x1, z1, eave, ridge, 4, false, at(x2), z2) if back else eave - 3
			for y in range(1, top + 1):
				stone(at(x2), y, z2, g, x2 + z2, 5, 10)
	_gable(cx - x1, z0, cx + x1, z1, eave, ridge, 4, roof_g() if wealth < 3 else &"slate", false)
	bx(-x1, eave - 4, z1 - 2, x1, eave - 1, z1, &"oak")                      # the truss over the open front
	for p: int in [-1, 1]:
		bar(Vector3(p * (x1 - 3), eave - 2, z1 - 1), Vector3(0, ridge - 5, z1 - 1), 1.4)
	bx(-1, eave - 2, z1 - 2, 1, ridge - 4, z1, &"oak")
	if rnd(3) < 0.5:                                                        # light through the back wall
		for a in range(-4, 5):
			for b in range(0, 13):
				if b < 9 or absi(a) < 13 - b:
					for z3 in range(z0, z0 + 4):
						gone(cx + a, 26 + b, z3)
					put(cx + a, 26 + b, z0 + 1, &"pane")
	var bz := 24
	for t: int in [-15, 13]:                                                # the bier
		for s: int in [0, 11]:
			bx(t, 1, bz + s, t + 1, 10, bz + s + 1, &"oak")
		bx(t, 9, bz, t + 1, 10, bz + 12, &"oak")
	for r: int in [0, 11]:
		bx(-26, 11, bz + r, 24, 12, bz + r + 1, &"doak")
	bx(-19, 11, bz + 2, 18, 12, bz + 10, &"plank")
	var who := rnd(4) < 0.6
	if who:                                                                 # under his cloth
		for x3 in range(-17, 16):
			var hh := 3 + (2 if x3 > 9 else 0) + (1 if x3 < -14 else 0)
			for z4 in range(bz + 2, bz + 11):
				var e := mini(z4 - bz - 2, bz + 10 - z4)
				bx(x3, 13, z4, x3, 12 + mini(hh, e + 1), z4, &"linen")
	else:
		bx(-19, 13, bz + 3, -14, 14, bz + 9, &"linen")
	for c: int in [-24, 22]:                                                 # candles at head and foot
		tub(c, 46 if c > 0 else 48, 1, 2, 0.0, 2.6, IRON)
		bx(c, 3, 46 if c > 0 else 48, c, 19, 46 if c > 0 else 48, IRON)
		tub(c, 46 if c > 0 else 48, 20, 20, 0.0, 2.0, IRON)
		bx(c, 21, 46 if c > 0 else 48, c, 25, 46 if c > 0 else 48, &"whitewash")
		bx(c - 1, 26, 46 if c > 0 else 48, c, 28, 46 if c > 0 else 48, &"lamp")
	bar(Vector3(-26, 1, 17), Vector3(-26, 34, 16), 0.7, &"wood")                 # the spade
	bx(-28, 1, 17, -24, 8, 17, IRON)
	if rnd(5) < 0.5:
		for f in 5:
			put(at(-8 + f * 4), 14 if who else 13, bz + 6, &"flower")
	lamp(x1 - 1, z1 + 1, 28, 0)
	bx(x1 - 1, 32, z1 - 1, x1 - 1, 33, z1 + 1, IRON)
	works_at("watch", 6, 50, 4, 34, 1)
	works_at("carry", -6, 50, -8, 34, 1)
	door = [cx, 0, d - 1, 28, 34]


## The burners' clamp: wood stacked under turf, smouldering for a week; it smokes from its top, and somebody has to stay awake by it.
func _charcoal_clamp() -> void:
	_begin()
	var r := 27.0 + rnd(2) * 3.0
	var hh := 34.0 + rnd(3) * 8.0
	var zc := 36
	var open := rnd(4) < 0.35                                                # still being covered: the wood is seen at its foot
	for z in range(zc - 32, zc + 33):
		for x in range(-32, 33):
			var q := Vector2(x, z - zc).length() / r
			var n := (VoxelVolume.fbm(float(x) * 0.12, float(z) * 0.12, sd, 3) - 0.5) * 0.16
			if q + n >= 1.0:
				continue
			var top := int(hh * sqrt(maxf(1.0 - (q + n) * (q + n), 0.0)))
			for y in range(-3, top + 1):
				if y < top - 3 and q < 0.6:
					continue
				var g: StringName = &"turf"
				if y < 6 or VoxelVolume.fbm(float(x) * 0.2, float(y) * 0.2 + float(z) * 0.2, sd + 5, 2) > 0.62:
					g = &"soil"
				if top > hh - 7.0:
					g = &"char" if VoxelVolume.hash3(x, y, z) < 0.6 else &"ash"
				put(at(x), y, z, g)
			if open and top < 17 and z > zc + 6:
				for y2 in range(1, top + 1):
					put(at(x), y2, z, &"bark" if posmod(x, 4) != 0 else &"freshoak")
	for v in 6 + int(rnd(5) * 4.0):                                             # the vents, by which the fire is led
		var a := TAU * float(v) / 9.0 + rnd(6)
		var vx := int(cos(a) * r * 0.8)
		var vz := zc + int(sin(a) * r * 0.8)
		var vy := vol.get_column_top(at(vx), vz) - Y0
		if vy > 0:
			put(at(vx), vy, vz, &"ember")
			put(at(vx + 1), maxi(vol.get_column_top(at(vx + 1), vz) - Y0, 0), vz, &"ash")
	var ty := int(hh)
	tub(0, zc, ty - 3, ty - 1, 0.0, 5.0, &"ash")
	tub(0, zc, ty - 1, ty, 0.0, 2.6, &"ember")
	smoke = Vector3i(cx, ty + 1, zc)
	for l: int in [-5, 5]:                                                     # the ladder against it
		bar(Vector3(-int(r) - 9, 0, zc + 10 + l), Vector3(-8, hh + 1.0, zc + 6 + l), 0.8)
	for k in 7:
		var t := (float(k) + 0.6) / 7.6
		var lx := roundi(lerpf(-r - 9.0, -8.0, t))
		bx(lx, roundi(hh * t), zc + 4 + int(4.0 * (1.0 - t)), lx, roundi(hh * t), zc + 13 + int(3.0 * (1.0 - t)), &"plank")
	bx(14, 7, 76, 22, 8, 84, &"plank")                                          # the stool on its one leg: who sleeps falls
	bx(18, -3, 80, 18, 6, 80, &"oak")
	_barrel(at(30), 0, 72)
	tub(30, 72, 11, 11, 0.0, 3.4, &"tunic")
	bar(Vector3(-22, 0, 74), Vector3(4, 3, 84), 0.7, &"wood")                     # the long rake
	bx(3, 0, 80, 4, 4, 88, &"oak")
	if rnd(7) < 0.6:                                                           # a hurdle against the wind
		hurdle(int(r) + 7, 14, int(r) + 7, 48, 26)
	for b in int(rnd(8) * 4.99):                                                # what is done already
		_sack(at(-36 + (b % 2) * 8), 0, 74 - (b / 2) * 8, &"soot")
	pole(36, 82, 36, 1)
	lamp(36, 82, 28, -4)
	works_at("tend", 4, zc + 38, 0, zc + 20)
	works_at("sit", 18, 91, 18, 80)
	door = [cx, 0, d - 1, 22, 34]


# ------------------------------------------------------------------ the town

## The town's water, brought in pipes: a house of stone with spouts on three sides, basins under them, a lantern on its roof.
func _conduit_house() -> void:
	_begin()
	var zc := 44
	var g: StringName = [&"cobble", &"brick", &"ashlar", &"ashlar"][wealth]
	var round_ := rnd(2) < 0.5
	var hh := 50 + int(rnd(3) * 10.0)
	var r := 18
	for z in range(-38, 39):
		for x in range(-38, 39):
			var q := eight(x, z) if round_ else maxf(absf(x), absf(z))
			if q <= 38.0:
				put(cx + x, -1, zc + z, &"found")
				shade(cx + x, 0, zc + z, &"slab", int(VoxelVolume.hash3(x / 9, 1, z / 9) * 2.99))
				if q > 36.0:
					put(cx + x, 0, zc + z, &"cobble")
			if q <= float(r):
				for y in range(1, hh + 1):
					var course := y in [1, 2, 3, hh - 1, hh] or y == 24
					if q > float(r) - 4.0 or y > hh - 3:
						stone(cx + x, y, zc + z, &"slab" if course else g, x + z, 6, 11)
			elif q <= float(r) + 2.0:
				put(cx + x, hh - 1, zc + z, &"slab")
	for v: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:            # a spout, a niche over it, a basin
		var t := Vector2i(-v.y, v.x)
		for a in range(-10, 11):
			for b in range(r + 1, r + 13):
				var p := Vector2i(cx, zc) + v * b + t * a
				var rim := absi(a) > 7 or b > r + 9
				box(p.x, 0, p.y, p.x, 9 if rim else 7, p.y, &"slab" if rim else &"tunic")
		for a2 in range(-6, 7):
			for y2 in range(26, 42):
				if y2 < 36 or absi(a2) < 42 - y2:
					var p2 := Vector2i(cx, zc) + v * r + t * a2
					gone(p2.x, y2, p2.y)
					var p3 := Vector2i(cx, zc) + v * (r - 1) + t * a2
					put(p3.x, y2, p3.y, &"bluewash" if wealth > 1 else &"soot")
		var sp := Vector2i(cx, zc) + v * (r + 1)
		for s in 3:
			box(sp.x + v.x * s, 17, sp.y + v.y * s, sp.x + v.x * s, 18, sp.y + v.y * s, &"lead")
		box(sp.x + v.x * 3, 8, sp.y + v.y * 3, sp.x + v.x * 3, 18, sp.y + v.y * 3, &"bluewash")
	var top := int(rnd(4) * 2.99)
	if top == 0:                                                              # a cap of lead or slate
		for k in 21:
			for z2 in range(-21, 22):
				for x2 in range(-21, 22):
					var q2 := eight(x2, z2) if round_ else maxf(absf(x2), absf(z2))
					if q2 <= 21.0 - k and q2 > 18.0 - k:
						shade(cx + x2, hh + k, zc + z2, &"slate", k / 4)
	elif top == 1:                                                            # a dome
		round_roof(cx, zc, 19.0, 3, &"sridge" if wealth > 1 else &"tile", func(q3: float) -> float: return float(hh) + sqrt(maxf(361.0 - q3 * q3, 0.0)))
	else:                                                                     # battlements round a flat roof
		for z3 in range(-r, r + 1):
			for x3 in range(-r, r + 1):
				var q4 := eight(x3, z3) if round_ else maxf(absf(x3), absf(z3))
				if q4 <= float(r) and q4 > float(r) - 3.0 and posmod(x3 + z3 + 60, 9) < 5:
					stack(cx + x3, hh + 1, hh + 6, zc + z3, g)
		bx(-4, hh + 1, zc - 4, 4, hh + 18, zc + 4, g)
	var yt := vol.get_column_top(cx, zc) - Y0 + 1
	bx(-3, yt, zc - 3, 3, yt, zc + 3, IRON)
	bx(-2, yt + 1, zc - 2, 2, yt + 6, zc + 2, &"lamp")
	bx(-3, yt + 7, zc - 3, 3, yt + 7, zc + 3, IRON)
	bx(0, yt + 8, zc, 0, yt + 10, zc, IRON)
	tub(13, zc + 34, 1, 8, 0.0, 4.0, &"plank")                                    # a pail somebody left
	works_at("fill", 0, zc + r + 19, 0, zc + r + 8, 1)
	works_at("fill", r + 19, zc, r + 8, zc, 1)
	door = [cx, 0, d - 1, 24, 34]


## A walk under cover along the market's edge, against the houses' fronts: posts or arches, a pent roof, a bench, a lamp in every other bay.
## It is walked from end to end; its back is open, for the doors of the houses it stands before.
func _arcade() -> void:
	_begin()
	var x1 := 76
	var n := 4 if rnd(2) < 0.5 else 3
	var bay := (x1 * 2) / n
	var zf := 52
	var arches := wealth >= 2
	var g: StringName = &"ashlar" if wealth == 3 else &"brick"
	flags(-x1, 4, x1, zf + 4)
	bx(-x1, 0, zf + 5, x1, 0, zf + 6, &"cobble")                                  # its kerb
	bx(-x1, -4, zf + 5, x1, -1, zf + 6, &"found")
	var hh := 50
	for k in n + 1:
		var x := -x1 + 3 + k * ((x1 * 2 - 6) / n)
		if arches:
			for z in range(zf - 4, zf + 3):
				for a in range(-4, 5):
					for y in range(-6, hh + 4):
						if absi(a) + absi(z - zf + 1) < 7 or y < 5:
							stone(at(x) + a, y, z, &"slab" if y in [30, 31] or y < 5 else g, a + z, 6, 9)
		else:
			bx(x - 3, -4, zf - 4, x + 3, 3, zf + 2, &"cobble")
			bx(x - 2, 4, zf - 3, x + 2, hh + 4, zf + 1, &"oak")
			for s: int in [-1, 1]:
				if (k > 0 or s > 0) and (k < n or s < 0):
					bar(Vector3(x + s * 2, 38, zf - 1), Vector3(x + s * 11, hh, zf - 1), 1.3)
		pole(x, 6, hh + 13, 1)                                                      # the post by the wall, beside no door
	if arches:                                                                      # the arches' own curve
		for xx in range(-x1, x1 + 1):
			var u := fposmod(float(xx + x1 - 3), float((x1 * 2 - 6) / n)) / float((x1 * 2 - 6) / n) * 2.0 - 1.0
			var lift := int(sqrt(maxf(1.0 - u * u, 0.0)) * 15.0)
			for y2 in range(34 + lift, hh + 6):
				for z2 in range(zf - 3, zf + 2):
					stone(at(xx), y2, z2, g, xx, 5, 9)
	else:
		bx(-x1, hh, zf - 3, x1, hh + 4, zf + 1, &"oak")
	bx(-x1, hh + 11, 5, x1, hh + 13, 7, &"oak")
	slope(-x1 - 2, x1 + 2, 2, zf + 7, hh + 19, hh + 6, roof_g() if wealth > 0 else &"shingle")
	for k2 in n:
		var xm := -x1 + 3 + bay * k2 + bay / 2
		if posmod(k2 + int(rnd(3) * 2.0), 2) == 0:
			bx(xm, 41, 30, xm, hh + 9, 30, IRON)
			bx(xm - 2, 36, 28, xm + 2, 40, 32, &"lamp")
			bx(xm - 2, 41, 28, xm + 2, 41, 32, IRON)
			bx(xm, hh + 6, 7, xm, hh + 8, zf - 3, &"oak")
		elif VoxelVolume.hash3(k2, 1, sd % 83) < 0.7:                                  # a bench between two posts, its back to the square
			bench(xm - 12, zf - 6, xm + 12, zf - 2)
	var mid := 0 if n == 3 else bay / 2                                               # the middle of a bay
	works_at("walk", -x1 + 9, 28, -x1 + 5, 52, 1)
	var px := -x1 + 3 + (x1 * 2 - 6) / n
	works_at("shelter", px + 9, 34, px, 48, 1)
	door = [at(mid), 0, d - 1, 24, 34]


## The town's beam: one great post and arm, two boards on chains, the stamped weights in their rack. For a market without a weigh house.
func _weigh_beam() -> void:
	_begin()
	bx(-26, -3, 12, 26, 0, 46, &"slab")
	var high := 58 + int(rnd(2) * 6.0)
	var twin := rnd(3) < 0.45
	if twin:
		for s: int in [-24, 24]:
			pole(s, 24, high + 4, 2)
			bar(Vector3(s, high - 10, 24), Vector3(s - signi(s) * 9, high + 1, 24), 1.2)
		bx(-28, high + 1, 22, 28, high + 5, 26, &"oak")
	else:
		bx(-3, -Y0, 14, 3, high + 6, 20, &"oak")
		bx(-2, high + 1, 14, 2, high + 5, 30, &"oak")
		bar(Vector3(0, high - 12, 20), Vector3(0, high + 1, 28), 1.4)
		for s2: int in [-1, 1]:
			bar(Vector3(s2 * 12, 0, 17), Vector3(s2 * 2, 18, 17), 1.4)
	bx(0, high - 6, 24, 0, high, 24, IRON)
	var tilt := int(rnd(4) * 5.0) - 2
	for x in range(-20, 21):
		var y := high - 8 + roundi(float(x) / 20.0 * float(tilt))
		bx(x, y, 23, x, y + 2, 25, &"oak" if absi(x) > 2 else IRON)
	for s3: int in [-1, 1]:
		var yb := high - 8 + s3 * tilt
		var yp := 10 + s3 * tilt
		for c: Vector2i in [Vector2i(-7, -7), Vector2i(7, -7), Vector2i(-7, 7), Vector2i(7, 7)]:
			rod(Vector3(at(s3 * 19), yb, 24), Vector3(at(s3 * 19) + c.x, yp + 2, 24 + c.y), 0.6, IRON)
		bx(s3 * 19 - 8, yp, 16, s3 * 19 + 8, yp + 1, 32, &"plank")
	match int(rnd(5) * 2.99):                                                          # what is on it today
		0:
			_sack(at(-19), 12 - tilt, 24)
		1:
			bx(-24, 12 - tilt, 19, -14, 19 - tilt, 29, &"linen")
			bx(-24, 15 - tilt, 19, -14, 15 - tilt, 29, &"rope")
		_:
			_barrel(at(-19), 12 - tilt, 24)
	for wt in 1 + int(rnd(6) * 2.99):
		bx(15 + wt * 4, 12 + tilt, 22, 17 + wt * 4, 16 + tilt, 25, IRON)
	bx(-38, 0, 14, -31, 10, 32, &"oak")                                                 # the weights nobody may own but the town
	bx(-38, 11, 13, -30, 11, 33, &"plank")
	for k in 4:
		bx(-36, 12, 15 + k * 4, -33, 13 + k, 17 + k * 4, IRON)
	pole(36, 18, 42, 1)
	lamp(36, 18, 34, -4)
	works_at("weigh", 5, 38, 15, 26, 1)
	works_at("bring", -19, 42, -19, 30, 1)
	door = [cx, 0, d - 1, 22, 34]


## The guilds' boards: whose trade may be worked here, each with its sign painted, under one little roof; the youngest guild lowest.
func _guild_boards() -> void:
	_begin()
	var n := 3 + int(rnd(2) * 1.99)
	var x1 := n * 13
	for s: int in [-x1, x1]:
		bx(s - 2, -Y0, 12, s + 2, 62, 16, &"oak")
		bx(s - 4, 0, 10, s + 4, 4, 18, &"cobble" if wealth < 2 else &"slab")
	bx(-x1, 16, 13, x1, 18, 15, &"oak")
	bx(-x1, 57, 13, x1, 60, 15, &"oak")
	bx(-x1, 36, 13, x1, 38, 15, &"oak")
	for q in 9:
		for s2: int in [-1, 1]:
			bx(-x1 - 5, 70 - q, 14 + s2 * q, x1 + 5, 71 - q, 14 + s2 * q, roof_g())
	bx(-x1, 60, 14, x1, 70, 14, &"oak")
	var fields: Array[StringName] = [&"rpaint", &"dpaint", &"ochre", &"whitewash", &"bluewash"]
	var names := TRADES.keys()
	var from := int(rnd(3) * names.size())
	var k := 0
	for row in 2:
		for c in n:
			var xa := -x1 + 4 + c * 26
			var yb := 39 if row == 0 else 19
			if row == 1 and VoxelVolume.hash3(c, 4, sd % 89) < 0.25:
				continue                                                                 # a place kept for the next
			var f := fields[(k + from) % fields.size()]
			var ink: StringName = &"ochre" if f in [&"rpaint", &"dpaint"] else &"doak"
			bx(xa, yb, 15, xa + 18, yb + 16, 16, f)
			bx(xa - 1, yb - 1, 15, xa + 19, yb - 1, 16, &"oak")
			bx(xa - 1, yb + 17, 15, xa + 19, yb + 17, 16, &"oak")
			var art: Array = TRADES[names[(k * 3 + from) % names.size()]]
			for r in art.size():
				for a in 9:
					if String(art[r])[a] == "o":
						box(at(xa + 9) - 8 + a * 2, yb + 14 - r * 2, 17, at(xa + 9) - 7 + a * 2, yb + 15 - r * 2, 17, ink)
			k += 1
	for l: int in [-x1 - 3, x1 + 3]:
		bx(l, 52, 14, l, 53, 20, IRON)
		bx(l - 2, 46, 18, l + 2, 51, 22, &"lamp")
		bx(l - 2, 45, 18, l + 2, 45, 22, IRON)
	works_at("read", 4, 32, 2, 17)
	door = [cx, 0, d - 1, 22, 34]


## What keeps the wheels off a house's corner: a stone leaned to it, by the seed a second; an iron ring for a rein.
func _corner_stone() -> void:
	_begin()
	var hh := 17 + int(rnd(2) * 8.0)
	var g: StringName = [&"rubble", &"cobble", &"slab", &"ashlar"][wealth]
	var two := rnd(3) < 0.5
	var lean := rnd(4) * 3.0
	for q: Array in ([[-6, 12, hh], [8, 12, hh - 5]] if two else [[0, 12, hh]]):
		for y in range(-6, int(q[2]) + 1):
			var t := maxf(float(y) / float(q[2]), 0.0)
			var r := lerpf(6.0, 4.2, t) if t < 0.86 else 3.0
			drum(at(int(q[0])), float(q[1]) - lean * t, y, y, 0.0, r, g)
	var rx := -6 if two else 0
	var zf := int(12.0 - lean * 0.7) + 5
	bx(rx, hh - 5, zf - 2, rx, hh - 5, zf + 1, IRON)
	for a in range(-3, 4):
		for b in range(-3, 4):
			if a * a + b * b in [5, 8, 9, 10]:
				put(at(rx + a), hh - 9 + b, zf + 1, IRON)
	if rnd(5) < 0.4:                                                                     # weeds where no wheel comes
		bush(14 if two else 9, 1, 8, 2.4, &"moss")
	works_at("tie", rx, 30, rx, 16)
	door = [cx, 0, d - 1, 20, 34]


## A light on a house's wall: a stone at its foot, a timber or pilaster up the wall behind it, the iron arm, the lantern. Its back is to the wall.
func _wall_lamp() -> void:
	_begin()
	var g: StringName = &"oak" if wealth < 2 else &"ashlar"
	var fw := 3 + int(rnd(5) * 3.99)
	bx(-fw, -6, 1, fw, 3 + int(rnd(6) * 7.0), 5, &"slab")
	bx(-2, 2, 1, 2, 72, 2, g)
	bx(-3, 70, 1, 3, 72, 3, g)
	var y := 50 + int(rnd(2) * 9.0)
	var out := 13 + int(rnd(3) * 4.0)
	var kind := int(rnd(4) * 2.99)
	bx(0, y + 12, 3, 0, y + 12, out, IRON)
	if kind == 0:
		bar(Vector3(0, y, 3), Vector3(0, y + 12, out - 3), 0.6, IRON)
	elif kind == 1:                                                                      # a scroll
		for k in 26:
			var a := float(k) / 25.0 * TAU * 0.8
			put(cx, y + 6 + roundi(sin(a) * 5.0), 8 + roundi(cos(a) * 5.0), IRON)
			put(cx, y + 6 + roundi(sin(a) * 5.0), 7 + roundi(cos(a) * 5.0), IRON)
	else:                                                                                # a chain up to the wall
		bar(Vector3(0, y + 19, 3), Vector3(0, y + 13, out), 0.4, IRON)
	bx(0, y + 10, out, 0, y + 11, out, IRON)
	bx(-3, y + 9, out - 3, 3, y + 9, out + 3, IRON)
	bx(-2, y + 2, out - 2, 2, y + 8, out + 2, &"lamp")
	for c: Vector2i in [Vector2i(-3, -3), Vector2i(3, -3), Vector2i(-3, 3), Vector2i(3, 3)]:
		bx(c.x, y + 1, out + c.y, c.x, y + 9, out + c.y, IRON)
	bx(-3, y + 1, out - 3, 3, y + 1, out + 3, IRON)
	works_at("light", 0, 22, 0, 4)
	door = [cx, 0, d - 1, 20, 34]


## Inside the gate: the way through stays free; on one hand the toll table under its awning with chest and book, on the other the bench of
## those who wait, the guard's rack, his brazier.
func _toll_court() -> void:
	_begin()
	var zt := 50
	var xs := 54                                                                          # the table's middle
	for x: int in [xs - 24, xs + 24]:
		pole(x, zt - 18, 56, 2)
		pole(x, zt + 14, 48, 1)
	bx(xs - 24, 55, zt - 19, xs + 24, 57, zt - 17, &"oak")
	bx(xs - 24, 47, zt + 13, xs + 24, 48, zt + 15, &"oak")
	if wealth < 2:
		for z in range(zt - 20, zt + 19):
			var y := roundi(lerpf(60.0, 49.0, float(z - zt + 20) / 38.0))
			for x2 in range(xs - 27, xs + 28):
				if posmod(x2 / 6, 2) == 0:
					cloth(at(x2), y, z, 1 + int(rnd(2) * 1.99))
				else:
					bx(x2, y - 1, z, x2, y, z, &"linen")
	else:
		slope(xs - 28, xs + 28, zt - 22, zt + 19, 62, 50, roof_g())
	bx(xs - 18, 12, zt - 5, xs + 14, 13, zt + 5, &"plank")                                    # the table, cloth to the ground
	bx(xs - 18, 0, zt + 4, xs + 14, 12, zt + 5, &"rpaint" if wealth > 0 else &"plank")
	for e: int in [xs - 18, xs + 14]:
		bx(e, 0, zt - 4, e, 12, zt + 4, &"oak")
	bx(xs - 12, 14, zt - 2, xs - 4, 15, zt + 2, &"linen")
	bx(xs - 8, 16, zt - 2, xs - 8, 16, zt + 2, &"soot")
	for c in 3 + int(rnd(3) * 3.0):
		bx(xs + 2 + c * 2, 14, zt - 1 + c % 3, xs + 2 + c * 2, 14 + c % 2, zt - 1 + c % 3, &"ochre")
	bx(xs - 3, 7, zt - 14, xs + 3, 8, zt - 9, &"plank")                                          # his stool, the chest
	bx(xs - 2, 0, zt - 13, xs + 2, 6, zt - 10, &"oak")
	bx(xs + 12, 0, zt - 16, xs + 22, 8, zt - 9, &"oak")
	bx(xs + 12, 4, zt - 16, xs + 22, 4, zt - 8, IRON)
	pole(xs - 26, zt + 26, 46, 1)                                                                # what it costs
	bx(xs - 31, 26, zt + 27, xs - 17, 42, zt + 27, &"plank")
	sheet(xs - 29, 28, zt + 28, 11, 12, &"whitewash")
	bx(-xs - 16, 6, zt - 26, -xs + 14, 7, zt - 21, &"plank")                                       # who waits
	for e2: int in [-xs - 15, -xs + 12]:
		bx(e2, -3, zt - 26, e2 + 1, 5, zt - 21, &"oak")
	var sp := 2 + int(rnd(4) * 3.99)
	for p: int in [-xs - 18, -xs + 8]:
		pole(p, zt + 2, 28, 1)
	bx(-xs - 18, 22, zt + 2, -xs + 8, 23, zt + 2, &"oak")
	for s in sp:
		bar(Vector3(-xs - 15 + s * 4, 0, zt + 6), Vector3(-xs - 15 + s * 4, 42, zt + 1), 0.5, &"wood")
		bx(-xs - 15 + s * 4, 42, zt + 1, -xs - 15 + s * 4, 46, zt + 1, IRON)
	var bz := zt + 34
	for q: Vector2i in [Vector2i(-6, 0), Vector2i(6, 0), Vector2i(0, 6)]:                               # the brazier
		bar(Vector3(-xs + q.x, 0, bz + q.y), Vector3(-xs + q.x / 2, 12, bz + q.y / 2), 0.6, IRON)
	tub(-xs, bz, 12, 16, 3.6, 5.6, IRON)
	tub(-xs, bz, 12, 15, 0.0, 4.0, &"char")
	tub(-xs, bz, 16, 16, 0.0, 3.6, &"ember")
	if rnd(5) < 0.55:                                                                         # goods held back
		_barrel(at(xs + 20), 0, zt + 28)
		bx(xs + 6, 0, zt + 24, xs + 14, 8, zt + 32, &"plank")
	else:
		for b in 3:
			_sack(at(xs + 6 + b * 8), 0, zt + 28)
	lamp(xs - 24, zt + 14, 34, -4)
	works_at("toll", xs - 2, zt - 24, xs, zt - 10)
	works_at("pay", xs - 4, zt + 16, xs - 4, zt + 5)
	works_at("guard", -xs + 16, zt + 24, -xs + 4, bz - 2)
	works_at("wait", -xs, zt - 12, -xs, zt - 22)
	door = [cx, 0, d - 1, 38, 44]


## The old town's steps, up a bank 1.5 m high: treads worn in their middle, a wall on both sides with something green on it, a rail, a lamp
## at the turn. Ground behind it is RISE higher.
func _old_steps() -> void:
	_begin()
	var g := mason()
	var half := 20 + int(rnd(2) * 5.0)
	var z0 := 28
	for k in RISE / 2:                                                                        # two up, six deep, a landing in the middle
		var y := RISE - k * 2 - 1
		var za := z0 + k * 6 + (12 if k >= 6 else 0)
		var zb := za + 5 + (12 if k == 5 else 0)
		for z in range(za, zb + 1):
			for x in range(-half, half + 1):
				var worn := 1 if absf(float(x) - sin(float(k)) * 4.0) < 8.0 and z == zb and VoxelVolume.hash3(x / 3, k, sd % 97) < 0.6 else 0
				for yy in range(-4, y + 1 - worn):
					stone(cx + x, yy, z, &"slab" if yy > y - 2 else g, x, 2, 13)
	for z2 in range(6, z0):
		for x2 in range(-half, half + 1):
			for y2 in range(-4, RISE):
				stone(cx + x2, y2, z2, &"slab" if y2 == RISE - 1 else g, x2 + z2, 5, 11)
	var zend := z0 + (RISE / 2) * 6 + 11
	for s: int in [-1, 1]:                                                                       # its flanks, stepped down, earth in the top
		for z3 in range(6, zend + 1):
			var t := clampf(float(z3 - z0) / float(zend - z0), 0.0, 1.0)
			var top := RISE + 8 - int(t * 4.0) * 6
			for a in range(half + 1, half + 13):
				for y3 in range(-6, top + 1):
					stone(cx + s * a, y3, z3, g, a + z3, 5, 10)
				if a > half + 3 and a < half + 10:
					put(cx + s * a, top, z3, &"soil")
					if VoxelVolume.fbm(float(z3) * 0.16, float(a) * 0.16 + float(s) * 9.0, sd, 2) > 0.5:
						stack(cx + s * a, top + 1, top + 1 + int(VoxelVolume.hash3(a, s, z3) * 4.0), z3, &"leaf" if VoxelVolume.hash3(z3, s, a) < 0.85 else &"flower")
	var hand := side                                                                              # the rail on one hand
	for k2 in 4:
		var z4 := z0 + 6 + k2 * 24
		var y4 := vol.get_column_top(cx + hand * (half - 1), mini(z4, zend)) - Y0
		stack(cx + hand * (half - 1), y4 + 1, y4 + 15, mini(z4, zend), IRON)
		if k2 < 3:
			var y5 := vol.get_column_top(cx + hand * (half - 1), mini(z4 + 24, zend)) - Y0
			rod(Vector3(cx + hand * (half - 1), y4 + 15, z4), Vector3(cx + hand * (half - 1), y5 + 15, mini(z4 + 24, zend)), 0.6, IRON)
	var lz := z0 + 40
	var ly := vol.get_column_top(at(-half - 7), lz) - Y0
	bx(-half - 8, ly + 1, lz - 1, -half - 6, ly + 34, lz + 1, &"oak" if wealth < 2 else IRON)
	lamp(-half - 7, lz, ly + 27, 5)
	if rnd(4) < 0.5:                                                                               # an urn at the foot
		tub(half + 7, zend + 6, 0, 8, 0.0, 4.6, &"pot")
		bush(half + 7, 11, zend + 6, 4.0, &"flower")
	works_at("rest", half - 8, z0 + 40, half + 4, z0 + 40, RISE - 12)
	works_at("top", half - 9, 16, half + 6, 16, RISE)
	door = [cx, 0, d - 1, 30, 34]


## A garden no larger than a room: a low wall with its gate, beds edged with tile, a vine over a bench, a water butt. For the plots behind the old
## town's houses and the ledges beside its steps.
func _terrace_garden() -> void:
	_begin()
	var x1 := 48
	var z0 := 6
	var z1 := 76
	var g := mason()
	for z in range(z0, z1 + 1):
		for x in range(-x1, x1 + 1):
			var e := mini(x1 - absi(x), mini(z - z0, z1 - z))
			if e < 4 and not (z > z1 - 4 and absi(x - 10) <= 11):
				for y in range(-6, 12):
					stone(at(x), y, z, g, x + z, 4, 10)
				put(at(x), 12, z, &"slab")
	for s: int in [-3, 23]:
		bx(s - 1, -6, z1 - 4, s + 1, 20, z1, &"oak" if wealth < 2 else g)
	bar(Vector3(21, 10, z1 - 4), Vector3(19, 10, z1 - 22), 0.8)
	bar(Vector3(21, 3, z1 - 4), Vector3(19, 3, z1 - 22), 0.8)
	for p in 5:
		bx(21 - p / 2, 2, z1 - 5 - p * 4, 21 - p / 2, 13, z1 - 5 - p * 4, &"ligger")
	var beds := 2 + int(rnd(2) * 1.99)
	var bw := 56 / beds
	for b in beds:                                                                                 # beds along x, a path to each
		var xa := -44 + b * bw
		bx(xa, 0, 38, xa + bw - 10, 3, 70, &"tile" if wealth > 1 else &"oak")
		bx(xa + 1, 1, 39, xa + bw - 11, 3, 69, &"soil")
		var kind := int(VoxelVolume.hash3(b, 3, sd % 101) * 3.99)
		for r in 5:
			for c in range(0, maxi((bw - 12) / 6, 1)):
				var px := xa + 4 + c * 6
				var pz := 42 + r * 6
				match kind:
					0:
						bush(px, 5, pz, 2.6, &"leaf")
					1:
						bx(px, 4, pz, px, 12 + (r + c) % 4, pz, &"oak")
						bush(px, 9, pz, 2.0, &"leaf")
						put(at(px + 1), 8, pz, &"rosewash")
					2:
						bx(px - 1, 4, pz - 1, px + 1, 5, pz + 1, &"tuft")
						put(at(px), 6, pz, &"flower")
						put(at(px), 7, pz, &"flower")
					_:
						bx(px, 4, pz - 2, px, 6 + (r + c) % 3, pz + 1, &"tuft")
	var xv0 := -42                                                                                  # the vine over its bench, along the back
	var xv1 := 14 + int(rnd(3) * 16.0)
	for x2: int in [xv0, (xv0 + xv1) / 2, xv1]:
		pole(x2, 26, 42, 1)
		bx(x2, 42, 10, x2, 43, 28, &"oak")
		pole(x2, 12, 42, 1)
	for z2: int in [12, 19, 26]:
		bx(xv0 - 2, 44, z2, xv1 + 2, 44, z2, &"ligger")
	for x3 in range(xv0 - 1, xv1 + 2):
		for z3 in range(10, 29):
			var f := VoxelVolume.fbm(float(x3) * 0.14, float(z3) * 0.14, sd, 2)
			if f > 0.47:
				put(at(x3), 45, z3, &"leaf")
				put(at(x3), 44, z3, &"leaf")
			if f > 0.66:
				put(at(x3), 43, z3, &"leaf")
				if posmod(x3 + z3, 7) == 0:
					bx(x3, 40, z3, x3, 42, z3, &"rpaint")
	for y2 in range(-4, 44):
		put(at(xv0 + 2) + int(sin(float(y2) * 0.3) * 1.4), y2, 13, &"bark")
		put(at(xv0 + 2), y2, 13, &"bark")
	bench(xv0 + 8, 13, xv0 + 38, 18)
	_barrel(at(40), 0, 14, 5, 13)
	tub(40, 14, 13, 13, 0.0, 4.0, &"tunic")
	bx(xv1, 36, 28, xv1, 37, 32, IRON)
	bx(xv1 - 1, 30, 31, xv1 + 1, 34, 33, &"lamp")
	bx(xv1 - 1, 35, 31, xv1 + 1, 35, 33, IRON)
	works_at("weed", -44 + beds * bw - 1, 50, -44 + beds * bw - 12, 50)
	works_at("sit", xv0 + 14, 25, xv0 + 14, 16)
	door = [at(10), 0, d - 1, 20, 34]


## Where the square's gutter ends: a stone hood over an iron grate, slabs falling to it from three sides. It stands at the lowest point.
func _gutter_mouth() -> void:
	_begin()
	var g := mason()
	var ww := 11 + int(rnd(2) * 5.0)
	for z in range(4, 34):
		for x in range(-ww - 6, ww + 7):
			put(at(x), -1, z, &"found")
			shade(at(x), 0, z, &"cobble", 3 if posmod(x, 6) == 0 or posmod(z, 7) == 0 else int(VoxelVolume.hash3(x / 6, 2, z / 7) * 2.99))
	for z2 in range(12, 26):                                                                         # the grate
		for x2 in range(-ww + 3, ww - 2):
			put(at(x2), 0, z2, IRON if posmod(x2, 3) == 0 or z2 in [12, 18, 25] else &"soot")
	var hh := 12 + int(rnd(3) * 7.0)
	var arch := rnd(4) < 0.5
	for z3 in range(3, 11):
		for x3 in range(-ww - 3, ww + 4):
			var over := absi(x3) < ww - 2
			var lift := int(sqrt(maxf(1.0 - pow(float(x3) / float(ww - 2), 2.0), 0.0)) * 4.0) if arch and over else 0
			for y in range(-5, hh + 1):
				if over and y > 0 and y < 5 + lift and z3 > 4:
					if z3 == 5:
						put(at(x3), y, z3, &"soot")
					continue
				stone(at(x3), y, z3, g, x3, 4, 9)
	bx(-ww - 4, hh + 1, 3, ww + 4, hh + 2, 11, &"slab")
	if rnd(5) < 0.5:                                                                                    # what the last rain left
		for l in 7:
			put(at(-ww + 5 + int(VoxelVolume.hash3(l, 1, sd % 103) * float(ww * 2 - 10))), 1, 14 + l, &"autumn")
	for s: int in [-1, 1]:                                                                               # the gutter's own cheeks, to the front
		bx(s * 5, 0, 34, s * 6, 1, 42, g)
	works_at("clear", 0, 28, 0, 10, 1)
	door = [cx, 0, d - 1, 20, 34]
