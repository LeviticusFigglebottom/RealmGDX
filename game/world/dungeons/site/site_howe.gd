extends RefCounted
## What the howe of a king is told by, from the hole the robbers came in by to the ship he lies in (SiteShapes lays them; SiteComposer writes
## them). In the thing's own frame: u to its right hand, v the way it faces, y from the floor. Runs on a worker.
##   ["downsteps", x, z, side, wide]     the steps the bearers came down by, their way in choked with earth, offerings on both cheeks
##   ["carved", x, z, side, y]           a long stone over a double door: horses, the bier, those who carried it, a ship under the sun
##   ["daylight", x, z, r, lean]         day through the hole in the roof, dust standing in it; earth and roots hang in from its rim
##   ["offerings", x, z]                 bowls, loaves, a wreath, candles somebody still sets there
##   ["ship", x, z, side, wide]          the whole ship he was buried in, her bow broken open: his seat is in her, and the light
##   ["rowers", x, z, side]              a bench of those who rowed him, their oars still up


static func lay(h: SiteShapes.Hand, q: Array) -> bool:
	match String(q[0]):
		"downsteps": _downsteps(h, int(q[4]))
		"carved": _carved(h, int(q[4]))
		"daylight": _daylight(h, int(q[3]), float(q[4]))
		"offerings": _offerings(h)
		"ship": _ship(h, int(q[4]))
		"rowers": _rowers(h)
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
	for i3 in 7:
		_hanging_root(h, Vector3((i3 - 3) * a * 0.27, 64.0, -19.0), 14.0 + _n(i3, 2, 8) * 16.0, i3)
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
		h.ball(q[0], 4.6, q[1], q[2], 2.0, q[2], &"brass")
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
				h.dot(26 + du, y0 + 18 + dy, 2, &"gold")
	for u in range(-62, 63, 4):                                 # a rope runs under them all
		h.box(u, y0 + 2 + (u / 4) % 2, 2, u + 2, y0 + 2 + (u / 4) % 2, 2, &"dplaster")


# ------------------------------------------------------------------ the king

const STRAKES := 9
const HIGH := 8.2                   # of one strake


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
		h.rod(stem[i3] + Vector3(0, 0, 4.4 - i3 * 0.3), stem[i3 + 1] + Vector3(0, 0, 4.2 - i3 * 0.3), 0.9, &"brass")
	for i4 in 6:
		h.rod(Vector3((i4 - 2.5) * 1.3, 50.0, 54.0 + _n(i4, 1, 1) * 3.0), Vector3((i4 - 2.5) * 1.6, 43.0 - _n(i4, 5, 1) * 6.0, 55.0 + _n(i4, 2, 1) * 4.0), 0.8, &"dtimber")
	h.ball(0.0, 128.0, 60.0, 5.4, 6.6, 9.5, &"dtimber")
	h.ball(0.0, 122.5, 71.0, 4.0, 4.6, 8.0, &"dtimber")
	h.box(-5, 121, 73, 5, 122, 75, &"brass")
	for s4: int in [-1, 1]:
		h.ball(s4 * 4.8, 130.0, 63.0, 1.7, 2.0, 2.0, &"brass")
		h.rod(Vector3(s4 * 2.6, 133.0, 54.0), Vector3(s4 * 3.8, 142.0, 52.0), 1.3, &"dtimber")
		h.rod(Vector3(s4 * 4.4, 122.0, 74.0), Vector3(s4 * 3.6, 112.0, 55.0), 0.7, &"brass")
	for k3 in 9:                                                # its mane, tufts of what was red
		h.rod(Vector3(0.0, 134.0 - k3 * 5.0, 50.5 + (k3 if k3 < 5 else 8 - k3)), Vector3((k3 % 3 - 1) * 2.0, 129.0 - k3 * 5.0, 44.0 + k3 * 1.2), 1.5, &"rug")
	for k4 in 5:                                                # the shields of those who rowed him here
		var t4 := 0.12 + k4 * 0.15
		var w4 := _broad(a, t4, 0.95) + 3.0
		for s3: int in [-1, 1]:
			h.shield(Vector3(s3 * w4, 67.0 * _sheer(t4), v0 + t4 * long), Vector3(s3, 0.0, 0.12), 11.0, &"rug" if (k4 + s3) % 2 else &"linen", &"linen" if (k4 + s3) % 2 else &"rug")
	# her mast and what is left of her sail, over him
	h.rod(Vector3(0, 0, -44), Vector3(0, 136, -44), 3.0, &"dtimber")
	h.rod(Vector3(-64, 128, -42), Vector3(64, 126, -42), 1.8, &"dtimber")
	for u in range(-60, 61):
		var end := 46 - int(_n(u / 3, 2, 77) * 16.0) - int(absf(sin(u * 0.11)) * 8.0)
		for d in end:
			if _n(u / 4, d / 5, 31) > 0.95:
				continue
			h.dot(u, 126 - d, -41 + roundi(sin(d / 46.0 * PI) * 5.0), &"linen" if posmod(u + 60, 24) < 12 else &"rug", 2 if d % 9 < 7 else 1)
	# in her: the high seat, gold about it, his fires
	h.box(-9, 0, -54, 9, 7, -40, &"dtimber")
	h.box(-9, 8, -54, 9, 36, -52, &"dtimber")
	for s5: int in [-1, 1]:
		h.box(s5 * 9 - 1, 8, -54, s5 * 9 + 1, 18, -40, &"dtimber")
		h.ball(s5 * 9.0, 39.0, -53.0, 2.6, 3.2, 2.6, &"gold")
		h.ball(s5 * 24.0, 1.0, -38.0, 11.0, 7.0, 13.0, &"gold")
		h.ball(s5 * 27.0, 5.0, -20.0, 4.5, 6.0, 4.5, &"rust")
		h.lamp("braziers", h.at(s5 * 22.0, 13.0, -6.0))
		h.box(s5 * 22 - 1, 0, -7, s5 * 22 + 1, 8, -5, &"iron")
		h.ball(s5 * 22.0, 10.0, -6.0, 4.4, 2.2, 4.4, &"iron")
		h.box(s5 * 22 - 2, 11, -8, s5 * 22 + 2, 13, -4, &"ember")
	for i5 in 34:                                               # she lies in the earth of the howe on both sides
		var sd := -1 if i5 % 2 else 1
		var vv := v0 + 4.0 + _n(i5, 3, 3) * 92.0
		var b0 := _broad(a, (vv - v0) / long, 0.5)
		h.ball(sd * (b0 + 5.0 + _n(i5, 5, 3) * 5.0), 1.0 + (28.0 - vv) * 0.05, vv, 8.0 + _n(i5, 6, 3) * 5.0, 5.0 + _n(i5, 7, 3) * 7.0 * clampf((30.0 - vv) / 90.0, 0.2, 1.0), 8.0, &"drock" if i5 % 4 == 0 else &"ddirt")
	for s7: int in [-1, 1]:                                     # fires on the earth outside her, so that one sees how great she is
		for v7: int in [34, -14]:
			var u7 := s7 * roundi(_broad(a, clampf((v7 - v0) / long, 0.0, 1.0), 0.6) + 17.0)
			h.rod(Vector3(u7, 0.0, v7), Vector3(u7, 9.0, v7), 1.3, &"iron")
			h.ball(u7, 11.0, v7, 4.4, 2.2, 4.4, &"iron")
			h.box(u7 - 2, 12, v7 - 2, u7 + 2, 13, v7 + 2, &"ember")
			h.lamp("braziers", h.at(u7, 15.0, v7))
	var out := h.out                                            # nothing else is put in her; he himself stands in the breach
	(h.rm.get_or_add("by_hand", []) as Array).append(Rect2i(h.x - (absi(out.x) * 66 + absi(out.y) * int(a + 16)), h.z - (absi(out.y) * 66 + absi(out.x) * int(a + 16)), (absi(out.x) * 66 + absi(out.y) * int(a + 16)) * 2, (absi(out.y) * 66 + absi(out.x) * int(a + 16)) * 2))
	for s6: int in [-1, 1]:
		var cu := s6 * (a * 0.5 + 18.0)
		var p := h.at(cu, 0.0, -4.0)
		var hx := int(a * 0.5 - 6.0) if out.x == 0 else 60
		var hz := 60 if out.x == 0 else int(a * 0.5 - 6.0)
		(h.rm.props as Array).append(Rect2i(int(p.x) - hx, int(p.z) - hz, hx * 2, hz * 2))


static func _rowers(h: SiteShapes.Hand) -> void:
	h.box(-26, 6, -4, 26, 8, 4, &"dplank")
	for u: int in [-22, 0, 22]:
		h.box(u - 2, 0, -3, u + 2, 5, 3, &"dtimber")
	for i in 3:
		var u2 := -17 + i * 17
		if _n(i, h.x, h.z) > 0.8:                               # one has got up
			h.rod(Vector3(u2, 1.0, 8.0), Vector3(u2 + 9.0, 1.0, 40.0), 1.0, &"dplank")
			continue
		SiteShapes.GREAT._sitter(h, u2, 0, 1, 1 + int(_n(i, h.z, 3) * 4.0))
		h.rod(Vector3(u2 + 5.0, 0.0, 8.0), Vector3(u2 + 6.0, 62.0 + _n(i, 1, h.x) * 8.0, 3.0), 1.0, &"dplank")
		h.slab(Vector3(u2 + 6.0, 62.0, 3.0), Vector3(u2 + 6.4, 80.0 + _n(i, 1, h.x) * 6.0, 1.5), 2.6, 0.8, &"dplank")
	h.keep(28, 11)
