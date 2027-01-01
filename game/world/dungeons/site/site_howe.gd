extends RefCounted
## What the howe of a king is told by, from the hole the robbers came in by to the ship he lies in (SiteShapes lays them; SiteComposer writes
## them). In the thing's own frame: u to its right hand, v the way it faces, y from the floor. Runs on a worker.
##   ["downsteps", x, z, side, wide]     the steps the bearers came down by, their way in choked with earth, offerings on both cheeks
##   ["carved", x, z, side, y]           a long stone over a double door: horses, the bier, those who carried it, a ship under the sun
##   ["daylight", x, z, r, lean]         day through the hole in the roof, dust standing in it; earth and roots hang in from its rim
##   ["offerings", x, z]                 bowls, loaves, a wreath, candles somebody still sets there
##   ["ship", x, z, side, wide]          the whole ship he was buried in, her bow broken open: his seat is in her, and the light
##   ["rowers", x, z, side, how]         a bench of those who rowed him, their hands on their oars; how 0 upright, 1 sunk together, 2 one has fallen
##   ["arms", x, z, side, n]             a shield on the wall between two crossed spears, n in a row
##   ["goods", x, z, side]               what was given him: a cauldron, a chest, bowls, blades stood in the heap
##   ["tier", x, z, side]                the grave of one of his guard: three steps of stone one can stand on, his pole over it

const DARK_METAL := &"iron"        # theme-lint: ok (VoxelPalette group id)
const WARM_METAL := &"brass"        # theme-lint: ok (VoxelPalette group id)
const BRIGHT := &"gold"        # theme-lint: ok (VoxelPalette group id)


static func lay(h: SiteShapes.Hand, q: Array) -> bool:
	match String(q[0]):
		"downsteps": _downsteps(h, int(q[4]))
		"carved": _carved(h, int(q[4]))
		"daylight": _daylight(h, int(q[3]), float(q[4]))
		"offerings": _offerings(h)
		"ship": _ship(h, int(q[4]))
		"rowers": _rowers(h, int(q[4]) if q.size() > 4 else 0)
		"arms": _arms(h, int(q[4]))
		"goods": _goods(h)
		"tier": _tier(h)
		_: return false
	return true


static func _n(a: float, b: float, c: float) -> float:
	return VoxelVolume.hash3(int(a), int(b), int(c))


# ------------------------------------------------------------------ the way in

static func _downsteps(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2
	for k in 9:                                                 # nine broad steps, each its own course of stones
		h.box(-a, k * 4, -28, a, k * 4 + 3, 27 - k * 6, &"sashlar")
	for s: int in [-1, 1]:
		for k2 in 4:                                            # the cheeks go down with them, a flat stone on each to set things on
			var v1 := 28 - k2 * 14
			h.box(s * (a + 5) - 4, 0, v1 - 14, s * (a + 5) + 4, 12 + k2 * 9, v1 - 1, &"sashlar")
			h.box(s * (a + 5) - 5, 13 + k2 * 9, v1 - 14, s * (a + 5) + 5, 14 + k2 * 9, v1, &"cstone")
			var u := s * (a + 5)
			var y := 15 + k2 * 9
			if k2 % 2 == 0:
				for i in 3:
					var tall := 2 + int(_n(i, k2, s) * 4.0)
					h.box(u - 3 + i * 3, y, v1 - 9 + i % 2 * 3, u - 3 + i * 3, y + tall, v1 - 9 + i % 2 * 3, &"wax")
					h.dot(u - 3 + i * 3, y + tall + 1, v1 - 9 + i % 2 * 3, &"ember")
				if k2 == 0:
					h.lamp("candles", h.at(u, y + 7.0, v1 - 8.0))
			else:
				h.ball(u, y + 2.0, v1 - 7.0, 3.6, 2.4, 3.6, &"rust")
				h.box(u - 1, y + 4, v1 - 8, u + 1, y + 6, v1 - 6, &"rust")
	for s2: int in [-1, 1]:                                     # the gate they came by: two leaning stones and what lay over them
		h.slab(Vector3(s2 * (a - 2.0), 36.0, -23.0), Vector3(s2 * (a - 6.0), 66.0, -24.0), 4.0, 4.0, &"cstone")
	h.slab(Vector3(-a - 3.0, 69.0, -23.0), Vector3(a + 3.0, 67.0, -23.0), 5.0, 3.6, &"cstone")
	for i2 in 26:                                               # and the howe has come in behind them
		var x := (_n(i2, 3, 5) * 2.0 - 1.0) * (a - 7.0)
		var y2 := 36.0 + _n(i2, 7, 2) * 26.0
		h.ball(x, y2, -25.0 + (62.0 - y2) * 0.22, 5.0 + _n(i2, 1, 9) * 4.0, 4.4, 4.5, &"drock" if i2 % 4 == 0 else &"ddirt")
	for i4 in 5:                                                # earth fills the way in from its foot to its head, so that no stone hangs in the air
		h.ball((i4 - 2) * a * 0.4, 42.0 + _n(i4, 4, 6) * 4.0, -28.0, a * 0.26, 14.0, 5.0, &"ddirt")
		h.ball((i4 - 2) * a * 0.4, 60.0, -27.0, a * 0.26, 8.0, 5.0, &"ddirt")
	for i3 in 7:
		var foot := Vector3((i3 - 3) * a * 0.27, 64.0, -19.0)
		_hanging_root(h, foot, 14.0 + _n(i3, 2, 8) * 16.0, i3)
		if i3 % 2 == 1:                                          # a stone in the grip of the roots: they close under it
			_gripped(h, foot + Vector3(0.0, -16.0 - _n(i3, 6, 8) * 8.0, 0.5), 4.2 + _n(i3, 9, 8) * 1.6, foot)
	h.keep(a + 11, 29)


## A root from `p` down, thinner and more crooked the lower it comes.
static func _hanging_root(h: SiteShapes.Hand, p: Vector3, long: float, seed_v: int) -> void:
	var at := p
	var n := 5
	for i in n:
		var to := at + Vector3((_n(i, seed_v, 11) - 0.5) * 7.0, -long / n, (_n(i, seed_v, 13) - 0.5) * 7.0)
		h.rod(at, to, 1.5 - 0.24 * i, &"dtimber")
		if i == 2:
			h.rod(to, to + Vector3((_n(3, seed_v, 17) - 0.5) * 10.0, -long * 0.22, (_n(5, seed_v, 19) - 0.5) * 10.0), 0.6, &"dtimber")
		at = to


## A stone of radius `r` at `c` that hangs in roots from `from`: four come down round it and meet beneath.
static func _gripped(h: SiteShapes.Hand, c: Vector3, r: float, from: Vector3) -> void:
	h.ball(c.x, c.y, c.z, r, r * 0.86, r * 0.9, &"drock")
	for k in 4:
		var a := TAU * (k + 0.4) / 4.0
		var side := Vector3(cos(a), 0.0, sin(a))
		h.rod(from + side * 1.2, c + side * (r * 0.8) + Vector3(0.0, r * 0.75, 0.0), 1.0, &"dtimber")
		h.rod(c + side * (r * 0.8) + Vector3(0.0, r * 0.75, 0.0), c + side * (r + 0.6) - Vector3(0.0, r * 0.2, 0.0), 0.9, &"dtimber")
		h.rod(c + side * (r + 0.6) - Vector3(0.0, r * 0.2, 0.0), c - Vector3(0.0, r + 0.6, 0.0), 0.8, &"dtimber")


static func _daylight(h: SiteShapes.Hand, r: int, lean: float) -> void:
	var top := h.fy
	while top < int(h.b.size.y) - 2 and bool(h.b.air(h.x + r + 4, top, h.z)):
		top += 1
	var up := top - h.fy
	for i in 22:                                                # the rim: earth and broken stone hang in round it
		var a := TAU * (i + _n(i, 1, 4) * 0.5) / 22.0
		var k := r + 1.0 + _n(i, 5, 4) * 4.0
		h.ball(cos(a) * k, up + 1.0 - _n(i, 2, 4) * 3.0, sin(a) * k, 4.0 + _n(i, 6, 4) * 3.0, 3.0 + _n(i, 8, 4) * 3.5, 4.0 + _n(i, 9, 4) * 3.0, &"drock" if i % 5 == 0 else &"ddirt")
		if i % 2 == 0:
			_hanging_root(h, Vector3(cos(a) * (k - 2.0), up - 2.0, sin(a) * (k - 2.0)), 10.0 + _n(i, 3, 4) * 24.0, i + 40)
	(h.b.anchors.get_or_add("rays", []) as Array).append({foot = h.at(0.0, 0.0, 0.0), r = float(r), high = float(int(h.b.size.y) - h.fy), lean = lean})
	for i2 in 16:                                               # what fell in with it
		var a2 := i2 * 2.4
		h.ball(cos(a2) * r * 0.9 * _n(i2, 4, 4), 0.6, sin(a2) * r * 0.9 * _n(i2, 7, 4), 1.4 + _n(i2, 5, 5) * 1.8, 1.3, 1.6, &"drock" if i2 % 3 else &"ddirt")


static func _offerings(h: SiteShapes.Hand) -> void:
	h.box(-13, 0, -6, 13, 2, 6, &"cstone")
	for q: Array in [[-9, 0, 3.0], [8, -2, 2.6]]:
		h.ball(q[0], 4.6, q[1], q[2], 2.0, q[2], WARM_METAL)
	for i in 3:
		h.ball(-2.0 + i * 3.0, 4.2, 3.0 - i, 1.9, 1.3, 1.5, &"straw")
	var ring: Array[Vector3] = []
	for k in 9:
		ring.append(Vector3(cos(TAU * k / 8.0) * 5.0 + 1.0, 3.6, sin(TAU * k / 8.0) * 3.6 - 1.0))
	for k2 in 8:
		h.rod(ring[k2], ring[k2 + 1], 0.9, &"dmoss")
	for u: int in [-12, 12, 4]:
		var tall := 3 + absi(u) % 4
		h.box(u, 3, 5, u, 3 + tall, 5, &"wax")
		h.dot(u, 4 + tall, 5, &"ember")
	h.lamp("candles", h.at(0.0, 9.0, 5.0))
	h.keep(14, 8)


## Who lies here, in one line of stone: the sun, the ship with the king on her, two horses, four who carry a bier.
const SHIP := [
	"..............#..............", ".............##..............", "............###..............", "...........####..............",
	"..........#####..............", ".#.......######...........#..", "##..........#............##..", ".##....#..#####..#......##...",
	"..##...#.#######.#.....##....", "...######################....", "....####################.....", ".....##################......"]
const BIER := [
	"......#########......", ".....###########.....", "#####################", "..#.....#...#.....#..", ".###...###.###...###.",
	"..#.....#...#.....#..", ".###...###.###...###.", ".###...###.###...###.", "..#.....#...#.....#..", "..#.....#...#.....#.."]


static func _carved(h: SiteShapes.Hand, y0: int) -> void:
	h.box(-64, y0, -1, 64, y0 + 25, 1, &"cstone")
	h.box(-67, y0 - 4, -1, 67, y0 - 1, 3, &"sashlar")
	h.box(-67, y0 + 26, -1, 67, y0 + 29, 3, &"sashlar")
	var put := func(rows: Array, u0: int, y: int, g: StringName) -> void:
		for r in rows.size():
			for c in String(rows[r]).length():
				if String(rows[r])[c] == "#":
					h.dot(u0 + c, y - r, 2, g)
	put.call(SHIP, -14, y0 + 19, &"dplaster")
	put.call(BIER, 36, y0 + 15, &"dplaster")
	put.call(SiteShapes.HORSE, -60, y0 + 18, &"dplaster")
	put.call(SiteShapes.HORSE, -38, y0 + 18, &"dplaster")
	for du in range(-4, 5):
		for dy in range(-4, 5):
			var d := du * du + dy * dy
			if d <= 9 or (d <= 20 and d >= 13):
				h.dot(26 + du, y0 + 18 + dy, 2, BRIGHT)
	for u in range(-62, 63, 4):                                 # a rope runs under them all
		h.box(u, y0 + 2 + (u / 4) % 2, 2, u + 2, y0 + 2 + (u / 4) % 2, 2, &"dplaster")


# ------------------------------------------------------------------ the king

const STRAKES := 9
const HIGH := 8.2                   # of one strake
const MAST_FOOT := 42.0              # so much of the mast stands for good
const BED := 9                      # how high he lies


## Half the hull's breadth at `t` (0 at the wall, 1 at the stem), `f` the share of her height.
static func _broad(a: float, t: float, f: float) -> float:
	return a * pow(maxf(0.0, 1.0 - pow(t, 2.4)), 0.62) * (0.5 + 0.5 * sqrt(f))


static func _sheer(t: float) -> float:
	return 1.0 + 0.36 * pow(t, 3.0)


static func _ship(h: SiteShapes.Hand, wide: int) -> void:
	var a := wide / 2.0 - 3.0
	var v0 := -64.0
	var long := 122.0
	var n := 12
	for i in n:                                                 # clinker built: each strake laps over the one below it
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var tm := (t0 + t1) * 0.5
		for s in STRAKES:
			var f := float(s + 1) / STRAKES
			var y0 := 3.0 + s * HIGH * _sheer(t0)
			var y1 := 3.0 + s * HIGH * _sheer(t1)
			var hh := 4.3 * _sheer(tm)
			for side: int in [-1, 1]:
				var u0 := _broad(a, t0, f)
				var u1 := _broad(a, t1, f)
				if minf(y0, y1) < 47.0 and minf(u0, u1) < 21.0:
					continue                                    # her bow is broken open from the ground to over a man's head
				if _n(i, s, side + 40) > 0.86 and s > 0 and s < STRAKES - 1:
					continue                                    # a board gone: the light comes out there
				h.slab(Vector3(side * u0, y0 + hh, v0 + t0 * long), Vector3(side * u1, y1 + hh, v0 + t1 * long), 1.2, hh, &"dplank" if (s + i) % 5 else &"dtimber")
	for side2: int in [-1, 1]:                                  # the rail, the ribs that stand over it, and splinters round the breach
		for i2 in n:
			var ta := float(i2) / n
			var tb := float(i2 + 1) / n
			h.rod(Vector3(side2 * (_broad(a, ta, 1.0) + 0.5), 4.0 + STRAKES * HIGH * _sheer(ta), v0 + ta * long), Vector3(side2 * (_broad(a, tb, 1.0) + 0.5), 4.0 + STRAKES * HIGH * _sheer(tb), v0 + tb * long), 1.9, &"dtimber")
			if i2 % 2 == 1 and i2 < 10:
				var w := _broad(a, ta, 1.0) - 2.5
				h.rod(Vector3(side2 * _broad(a, ta, 0.2), 4.0, v0 + ta * long), Vector3(side2 * w, 40.0, v0 + ta * long), 1.7, &"dtimber")
				h.rod(Vector3(side2 * w, 40.0, v0 + ta * long), Vector3(side2 * (w - 1.0), 86.0 + _n(i2, side2, 6) * 7.0, v0 + ta * long), 1.6, &"dtimber")
		for k in 7:
			var y := 5.0 + k * 6.0
			h.rod(Vector3(side2 * 23.0, y, 30.0 - k * 0.5), Vector3(side2 * (18.0 - _n(k, side2, 3) * 3.0), y + (_n(k, side2, 8) - 0.5) * 8.0, 42.0 + _n(k, side2, 9) * 12.0), 1.1, &"dplank")
	# the stem, whole from over the breach, and the horse it carries
	var stem: Array[Vector3] = [Vector3(0, 49, 55), Vector3(0, 66, 60), Vector3(0, 84, 63), Vector3(0, 100, 62), Vector3(0, 114, 57), Vector3(0, 124, 54)]
	for i3 in stem.size() - 1:
		h.rod(stem[i3], stem[i3 + 1], 4.4 - i3 * 0.35, &"dtimber")
		h.rod(stem[i3] + Vector3(0, 0, 4.4 - i3 * 0.3), stem[i3 + 1] + Vector3(0, 0, 4.2 - i3 * 0.3), 0.9, WARM_METAL)
	for i4 in 6:
		h.rod(Vector3((i4 - 2.5) * 1.3, 50.0, 54.0 + _n(i4, 1, 1) * 3.0), Vector3((i4 - 2.5) * 1.6, 43.0 - _n(i4, 5, 1) * 6.0, 55.0 + _n(i4, 2, 1) * 4.0), 0.8, &"dtimber")
	h.ball(0.0, 128.0, 60.0, 5.4, 6.6, 9.5, &"dtimber")
	h.ball(0.0, 122.5, 71.0, 4.0, 4.6, 8.0, &"dtimber")
	h.box(-5, 121, 73, 5, 122, 75, WARM_METAL)
	for s4: int in [-1, 1]:
		h.ball(s4 * 4.8, 130.0, 63.0, 1.7, 2.0, 2.0, WARM_METAL)
		h.rod(Vector3(s4 * 2.6, 133.0, 54.0), Vector3(s4 * 3.8, 142.0, 52.0), 1.3, &"dtimber")
		h.rod(Vector3(s4 * 4.4, 122.0, 74.0), Vector3(s4 * 3.6, 112.0, 55.0), 0.7, WARM_METAL)
	for k3 in 9:                                                # its mane, tufts of what was red
		h.rod(Vector3(0.0, 134.0 - k3 * 5.0, 50.5 + (k3 if k3 < 5 else 8 - k3)), Vector3((k3 % 3 - 1) * 2.0, 129.0 - k3 * 5.0, 44.0 + k3 * 1.2), 1.5, &"rug")
	for k4 in 5:                                                # the shields of those who rowed him here
		var t4 := 0.12 + k4 * 0.15
		var w4 := _broad(a, t4, 0.95) + 3.0
		for s3: int in [-1, 1]:
			h.shield(Vector3(s3 * w4, 67.0 * _sheer(t4), v0 + t4 * long), Vector3(s3, 0.0, 0.12), 11.0, &"rug" if (k4 + s3) % 2 else &"linen", &"linen" if (k4 + s3) % 2 else &"rug")
	# her mast and what is left of her sail, over him: from a cleft in it upward it can come down (LordShip)
	h.rod(Vector3(0, 0, -44), Vector3(0, MAST_FOOT, -44), 3.2, &"dtimber")
	for i9 in 5:
		h.rod(Vector3(cos(i9 * 1.26) * 2.2, MAST_FOOT - 2.0, -44.0 + sin(i9 * 1.26) * 2.2), Vector3(cos(i9 * 1.26) * 2.4, MAST_FOOT + 3.0 + _n(i9, 4, 4) * 6.0, -44.0 + sin(i9 * 1.26) * 2.4), 0.7, &"dtimber")
	h.moves("mast", "mast", Vector3(0, MAST_FOOT, -44), Vector2(0, 1), true)
	h.rod(Vector3(0, MAST_FOOT, -44), Vector3(0, 136, -44), 3.0, &"dtimber")
	h.rod(Vector3(-60, 128, -42), Vector3(60, 126, -42), 1.8, &"dtimber")
	for y9: float in [64.0, 96.0, 121.0]:
		h.rod(Vector3(0, y9, -44), Vector3(0, y9 + 2.6, -44), 3.7, DARK_METAL)
	for i8 in 12:                                               # the sail in its breadths, red and what was white, each eaten away to another length
		var su := -55.0 + i8 * 10.0
		var long8 := 30.0 + _n(i8, 2, 77) * 20.0 - absf(su) * 0.12
		var was8 := Vector3(su, 126.0, -41.0)
		for k8 in 5:
			var t8 := (k8 + 1) / 5.0
			var to8 := Vector3(su + (_n(i8, k8, 5) - 0.5) * 1.6, 126.0 - long8 * t8, -41.0 + sin(t8 * PI * 0.8) * 6.0)
			if k8 < 4 or _n(i8, 9, 3) > 0.4:
				h.slab(was8, to8, 4.9 - (1.6 * _n(i8, k8, 8) if k8 > 2 else 0.0), 0.35, &"linen" if i8 % 2 else &"rug")
			was8 = to8
	h.stays()
	# where he lies until somebody comes: a low bed of planks before his high seat, two horses' heads at its foot
	h.box(-9, 0, -37, 9, 5, -4, &"dtimber")
	h.box(-10, 6, -38, 10, BED - 1, -3, &"dplank")
	for sb: int in [-1, 1]:
		h.rod(Vector3(sb * 9.0, 4.0, -3.0), Vector3(sb * 9.6, 15.0, -1.5), 1.2, &"dtimber")
		h.ball(sb * 9.6, 16.5, -0.4, 1.7, 2.0, 2.9, &"dtimber")
	# in her: the high seat, gold about it, his fires
	h.box(-9, 0, -54, 9, 7, -40, &"dtimber")
	h.box(-9, 8, -54, 9, 36, -52, &"dtimber")
	for s5: int in [-1, 1]:
		h.box(s5 * 9 - 1, 8, -54, s5 * 9 + 1, 18, -40, &"dtimber")
		h.ball(s5 * 9.0, 39.0, -53.0, 2.6, 3.2, 2.6, BRIGHT)
		h.ball(s5 * 24.0, 1.0, -38.0, 11.0, 7.0, 13.0, BRIGHT)
		h.ball(s5 * 27.0, 5.0, -20.0, 4.5, 6.0, 4.5, &"rust")
		h.lamp("braziers", h.at(s5 * 22.0, 13.0, -6.0))
		h.box(s5 * 22 - 1, 0, -7, s5 * 22 + 1, 8, -5, DARK_METAL)
		h.ball(s5 * 22.0, 10.0, -6.0, 4.4, 2.2, 4.4, DARK_METAL)
		h.box(s5 * 22 - 2, 11, -8, s5 * 22 + 2, 13, -4, &"ember")
	for i5 in 34:                                               # she lies in the earth of the howe on both sides
		var sd := -1 if i5 % 2 else 1
		var vv := v0 + 4.0 + _n(i5, 3, 3) * 92.0
		var b0 := _broad(a, (vv - v0) / long, 0.5)
		h.ball(sd * (b0 + 5.0 + _n(i5, 5, 3) * 5.0), 1.0 + (28.0 - vv) * 0.05, vv, 8.0 + _n(i5, 6, 3) * 5.0, 5.0 + _n(i5, 7, 3) * 7.0 * clampf((30.0 - vv) / 90.0, 0.2, 1.0), 8.0, &"drock" if i5 % 4 == 0 else &"ddirt")
	var out := h.out                                            # nothing else is put in her; he himself stands in the breach
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - (absi(out.x) * 66 + absi(out.y) * int(a + 16)), h.z - (absi(out.y) * 66 + absi(out.x) * int(a + 16)), (absi(out.x) * 66 + absi(out.y) * int(a + 16)) * 2, (absi(out.y) * 66 + absi(out.x) * int(a + 16)) * 2))
	for s6: int in [-1, 1]:
		var cu := s6 * (a * 0.5 + 18.0)
		var p := h.at(cu, 0.0, -4.0)
		var hx := int(a * 0.5 - 6.0) if out.x == 0 else 60
		var hz := 60 if out.x == 0 else int(a * 0.5 - 6.0)
		(h.rm.props as Array).append(Rect2i(int(p.x) - hx, int(p.z) - hz, hx * 2, hz * 2))


## One of those who rowed him, bones on the bench at `u`: his back bent by `bow` and over to one side by `side`, both hands on an oar that
## stands before him. His head and his oar can move (SiteMovers). `hat`: 0 bare, 1 an iron cap, 2 a cap with a guard for the nose, 3 hair left.
static func _oarsman(h: SiteShapes.Hand, i: int, u: float, bow: float, side: float, hat: int) -> void:
	h.ball(u, 9.2, 0.0, 2.9, 1.3, 1.8, &"bone")
	var was := Vector3(u, 10.0, 0.0)
	for k in 6:
		var f := (k + 1) / 6.0
		var to := Vector3(u + side * f * f, 12.0 + k * (1.9 - bow * 0.07), bow * pow(f, 1.6))
		h.rod(was, to, 0.65, &"bone")
		if k > 1:
			for s: int in [-1, 1]:
				h.rod(to, to + Vector3(s * 2.8, -0.9, 0.9), 0.4, &"bone")
				h.rod(to + Vector3(s * 2.8, -0.9, 0.9), to + Vector3(s * 1.2, -1.7, 3.0), 0.36, &"bone")
		was = to
	h.rod(was + Vector3(-3.6, -0.2, 0.0), was + Vector3(3.6, -0.2, 0.0), 0.65, &"bone")
	var oar := Vector3(u + side * 0.3, 0.0, bow + 6.6)           # both hands on it, one above the other
	for s2: int in [-1, 1]:
		var grip := oar + Vector3(s2 * 0.9, 17.0 + s2 * 1.6, -0.3)
		var elbow := was + Vector3(s2 * 4.6, -5.6, 1.6)
		h.rod(was + Vector3(s2 * 3.6, -0.2, 0.0), elbow, 0.62, &"bone")
		h.rod(elbow, grip, 0.5, &"bone")
		h.ball(grip.x, grip.y, grip.z, 1.0, 0.95, 1.1, &"bone")
		h.rod(Vector3(u + s2 * 1.8, 9.0, 0.0), Vector3(u + s2 * 2.8, 9.4, 6.4), 0.75, &"bone")
		h.rod(Vector3(u + s2 * 2.8, 9.4, 6.4), Vector3(u + s2 * 2.6, 1.0, 5.8), 0.6, &"bone")
		h.ball(u + s2 * 2.6, 0.6, 7.0, 1.0, 0.6, 2.0, &"bone")
	h.moves("oar%d" % i, "oar", oar, Vector2(0, 1), true)
	h.rod(oar + Vector3(0.0, 0.6, 0.0), oar + Vector3(0.6, 52.0, -0.6), 0.85, &"dtimber")
	h.slab(oar + Vector3(0.6, 50.0, -0.6), oar + Vector3(0.8, 70.0 + _n(i, 1, h.x) * 4.0, -0.8), 2.7, 0.55, &"dplank")
	h.stays()
	h.moves("head%d" % i, "head", was, Vector2(0, 1))
	h.rod(was, was + Vector3(0.0, 1.6, 0.4), 0.6, &"bone")
	var c := was + Vector3(0.0, 3.8, 0.9)
	h.skull(c, Vector2(0, 1))
	match hat:
		1, 2:
			h.ball(c.x, c.y + 1.5, c.z - 0.3, 2.65, 1.9, 2.65, DARK_METAL)
			h.ball(c.x, c.y + 0.7, c.z - 0.3, 2.85, 0.5, 2.85, &"rust")
			h.ball(c.x, c.y + 3.5, c.z - 0.3, 0.6, 0.7, 0.6, WARM_METAL)
			if hat == 2:
				h.rod(Vector3(c.x, c.y + 0.9, c.z + 2.4), Vector3(c.x, c.y - 1.2, c.z + 2.7), 0.38, &"rust")
				for s3: int in [-1, 1]:
					h.slab(Vector3(c.x + s3 * 2.3, c.y + 0.6, c.z), Vector3(c.x + s3 * 2.2, c.y - 2.4, c.z + 0.5), 0.9, 0.3, DARK_METAL)
		3:
			for k3 in 7:
				var a := PI * (0.05 + k3 * 0.15)
				var top := c + Vector3(cos(a) * 1.5, 1.7, -0.5 - sin(a) * 0.7)
				h.rod(top, c + Vector3(cos(a) * 2.4, -0.4, -0.9 - sin(a) * 1.6), 0.45, &"straw")
				h.rod(c + Vector3(cos(a) * 2.4, -0.4, -0.9 - sin(a) * 1.6), c + Vector3(cos(a) * 2.5, -4.6 - _n(k3, i, 5) * 2.4, -1.0 - sin(a) * 1.7), 0.4, &"straw")
	h.stays()


## A bench of those who rowed him. `how`: 0 upright still, 1 sunk against one another, 2 one of them has fallen off it.
static func _rowers(h: SiteShapes.Hand, how := 0) -> void:
	h.box(-26, 6, -4, 26, 8, 4, &"dplank")
	for u: int in [-22, 0, 22]:
		h.box(u - 2, 0, -3, u + 2, 5, 3, &"dtimber")
	for i in 3:
		var u2 := -17.0 + i * 17.0
		if how == 2 and i == 1:                                 # he lies as he fell, and his oar across him
			_fallen_man(h, u2 + 2.0, 13.0)
			continue
		if how == 0:
			_oarsman(h, i, u2, 0.6 + _n(i, h.z, 3) * 1.4, (_n(i, h.x, 5) - 0.5) * 1.2, 1 + (i + int(_n(h.x, h.z, 2) * 3.0)) % 3)
		else:
			_oarsman(h, i, u2, 2.6 + _n(i, h.z, 3) * 2.2, (3.4 if how == 1 else 1.6) * (1.0 if _n(h.x, h.z, 9) > 0.5 else -1.0) * (0.7 + 0.3 * i), (i + int(_n(h.x, h.z, 2) * 4.0)) % 4)
	h.keep(28, 11)


static func _fallen_man(h: SiteShapes.Hand, u: float, v: float) -> void:
	h.rod(Vector3(u - 6.0, 0.8, v - 3.0), Vector3(u + 5.0, 0.9, v + 1.5), 0.65, &"bone")
	for k in 5:
		var c := Vector3(u - 4.0 + k * 1.7, 1.0, v - 2.2 + k * 0.7)
		for s: int in [-1, 1]:
			h.rod(c, c + Vector3(-0.6 * s, 0.9, s * 2.4), 0.36, &"bone")
	h.skull(Vector3(u + 9.0, 1.9, v + 2.6), Vector2(0.6, 1.0))
	h.ball(u + 14.0, 1.3, v + 6.0, 2.7, 1.6, 2.7, DARK_METAL)      # his cap has rolled off
	h.ball(u - 7.0, 1.0, v - 3.4, 1.8, 1.0, 2.6, &"bone")
	h.rod(Vector3(u - 7.0, 0.8, v - 4.5), Vector3(u - 13.0, 0.7, v - 1.0), 0.7, &"bone")
	h.rod(Vector3(u - 13.0, 0.7, v - 1.0), Vector3(u - 18.0, 0.7, v - 4.0), 0.55, &"bone")
	h.rod(Vector3(u - 7.0, 0.8, v - 2.0), Vector3(u - 12.0, 0.7, v + 4.0), 0.7, &"bone")
	h.rod(Vector3(u + 4.0, 0.8, v + 3.6), Vector3(u + 7.0, 0.7, v + 9.0), 0.6, &"bone")
	h.rod(Vector3(u - 26.0, 0.9, v + 6.0), Vector3(u + 22.0, 1.4, v + 10.0), 0.85, &"dtimber")
	h.slab(Vector3(u + 20.0, 1.3, v + 9.8), Vector3(u + 40.0, 1.1, v + 11.4), 2.7, 0.55, &"dplank")


# ------------------------------------------------------------------ his hall

static func _arms(h: SiteShapes.Hand, n: int) -> void:
	for i in n:
		var u := (i - (n - 1) * 0.5) * 30.0
		var y := 44.0 + _n(i, h.x, h.z) * 3.0
		for s: int in [-1, 1]:
			h.rod(Vector3(u - s * 11.0, y - 20.0, 1.2), Vector3(u + s * 12.0, y + 22.0, 1.4), 0.75, &"dtimber")
			h.slab(Vector3(u + s * 12.0, y + 22.0, 1.4), Vector3(u + s * 15.0, y + 28.0, 1.4), 1.3, 0.4, DARK_METAL)
		if _n(i, h.z, 7) < 0.82:
			h.shield(Vector3(u, y, 2.6), Vector3(0.0, 0.0, 1.0), 9.5, &"rug" if (i + h.x) % 2 else &"linen", &"dtimber" if (i + h.z) % 3 == 0 else (&"linen" if (i + h.x) % 2 else &"rug"))
		else:                                                   # this one has come down and leans under its spears
			h.shield(Vector3(u + 4.0, 9.0, 4.5), Vector3(0.1, 0.35, 0.93).normalized(), 9.5, &"rug", &"linen")


static func _goods(h: SiteShapes.Hand) -> void:
	h.ball(-12.0, 6.5, -2.0, 7.0, 6.5, 7.0, DARK_METAL)           # the cauldron on its three feet
	h.ball(-12.0, 12.4, -2.0, 7.6, 1.0, 7.6, &"rust")
	for k in 3:
		h.rod(Vector3(-12.0 + cos(k * 2.1) * 5.0, 3.0, -2.0 + sin(k * 2.1) * 5.0), Vector3(-12.0 + cos(k * 2.1) * 7.0, 0.0, -2.0 + sin(k * 2.1) * 7.0), 0.9, DARK_METAL)
	h.box(4, 0, -9, 21, 8, 1, &"dplank")                        # a chest, its lid thrown back
	h.slab(Vector3(4.0, 12.0, -10.0), Vector3(21.0, 12.0, -10.0), 0.8, 4.4, &"dplank")
	for b: int in [6, 19]:
		h.box(b, 0, 1, b + 1, 9, 2, DARK_METAL)
	for i in 9:
		h.ball(7.0 + _n(i, 1, 6) * 11.0, 8.6 + _n(i, 2, 6) * 1.6, -4.0 + (_n(i, 3, 6) - 0.5) * 7.0, 1.8, 1.2, 1.6, BRIGHT)
	for i2 in 16:                                               # what has run out over the floor
		var a := _n(i2, 4, h.x) * PI
		var r := 3.0 + _n(i2, 5, h.z) * 12.0
		h.ball(4.0 + cos(a) * r * 1.3, 0.8, 4.0 + sin(a) * r * 0.7, 1.7, 0.9, 1.7, BRIGHT if i2 % 4 else WARM_METAL)
	h.ball(-1.0, 2.0, 5.0, 3.6, 2.0, 3.6, WARM_METAL)
	for i3 in 3:                                                # blades stood in the heap, one on its side
		var u := -3.0 + i3 * 3.6
		h.slab(Vector3(u, 2.0, -7.0), Vector3(u + (i3 - 1) * 5.0, 26.0 + i3 * 2.0, -10.0), 1.2, 0.35, DARK_METAL)
		h.rod(Vector3(u + (i3 - 1) * 5.6 - 3.0, 26.5 + i3 * 2.0, -10.0), Vector3(u + (i3 - 1) * 5.6 + 3.0, 26.5 + i3 * 2.0, -10.0), 0.6, WARM_METAL)
		h.rod(Vector3(u + (i3 - 1) * 5.0, 26.5 + i3 * 2.0, -10.0), Vector3(u + (i3 - 1) * 6.4, 32.5 + i3 * 2.0, -10.4), 0.65, &"dtimber")
	h.shield(Vector3(-20.0, 8.6, -4.0), Vector3(-0.15, 0.4, 0.9).normalized(), 9.0, &"rug", &"linen")
	h.keep(24, 13)


## The steps of it are a man's own (four voxels): one goes up on every side, he comes after, and may be met from above.
static func _tier(h: SiteShapes.Hand) -> void:
	for k in 3:
		h.box(-32 + k * 6, k * 4, -26 + k * 6, 32 - k * 6, k * 4 + 3, 26 - k * 6, &"sashlar" if k < 2 else &"cstone")
	var w := 32 - 12
	for u in range(-w + 4, w - 3):                                # a line cut round the slab
		for v: int in [-10, 10]:
			h.dot(u, 11, v, WARM_METAL, 0)
	h.rod(Vector3(-w - 4.0, 8.0, -18.0), Vector3(-w - 4.5, 74.0, -18.0), 1.4, &"dtimber")
	h.rod(Vector3(-w - 4.5, 70.0, -18.0), Vector3(-w + 13.0, 71.0, -18.0), 0.8, &"dtimber")
	for i in 4:
		var was := Vector3(-w - 1.0 + i * 4.0, 70.0, -18.0)
		for k2 in 4:
			var to := was + Vector3(sin(k2 + i) * 0.5, -7.0 + _n(i, k2, 4) * 1.5, sin(k2 * 1.4 + i) * 0.9)
			h.slab(was, to, 1.95, 0.3, &"rug" if i % 2 else &"dcloth")
			was = to
	h.skull(Vector3(w + 6.0, 10.4, -17.0), Vector2(-0.3, 1.0))
