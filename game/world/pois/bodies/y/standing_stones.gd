extends RefCounted
## The standing stones: weathered menhirs older than any name, the grass between them laid flat, and in the turf the shade of every
## stone lying towards the same one, the tallest, whatever the hour.
##   plan    from the seed: a `ring`; a `henge` of gates in a horseshoe; a `dance`, stones rising in a spiral to the king; an `avenue`
##           that leads through a bank to a king stone in the middle of small ones
##   card    ritual: at the tallest stone (a hand burns pale on it, candles, flowers); rest: on the fallen stone (a small fire's ash)
##   wear    how they lean, how many lie; ruined: more down, the king split

const L := preload("res://world/pois/bodies/y/land_shapes.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(s, n, 29)
	var form: String = ["ring", "henge", "dance", "avenue"][L.pick(s, 10, 4)]
	var tn := L.tones(c, "rubble")
	var old := float(spec["wear"])
	var ruin := String(spec["state"]) == "ruined"
	var falls := 0.06 + old * 0.12 + (0.3 if ruin else 0.0)
	var slab := 0.75 + 0.6 * float(u.call(2))                                # thin blades or thick posts
	var king_h := 4.3 + 1.1 * float(u.call(3))
	var king := Vector2(0.0, -6.6)
	var stones: Array = []                                                   # [x, z, w, h, d, yaw]
	match form:
		"ring":
			var r := 7.0 + 1.6 * float(u.call(4))
			king = Vector2(0.0, -r)
			var n := 9 + int(float(u.call(5)) * 5.0)
			for q in range(1, n):
				var a := -PI * 0.5 + (float(q) + 0.3 * (c.h(q, 1) - 0.5)) * TAU / float(n)
				var p := Vector2(cos(a), sin(a)) * r * (0.97 + 0.06 * c.h(q, 2))
				if absf(p.x) < 1.5 and p.y > 0.0:
					p.x = 1.6 * (1.0 if p.x >= 0.0 else -1.0)
				stones.append([p.x, p.y, 1.0 + 0.5 * c.h(q, 3), 1.7 + 1.5 * c.h(q, 4), 0.55 * slab, -a + PI * 0.5])
		"henge":
			king = Vector2(0.0, -2.2)
			king_h = 5.0 + 0.4 * float(u.call(4))
			_gates(c, tn, falls, u)
			for q in 13:                                                     # the small blue ones round about
				var a := -PI * 0.5 + (float(q) + 0.5) * TAU / 13.0
				var p := Vector2(cos(a), sin(a)) * 9.2
				if (absf(p.x) > 1.6 or p.y < 0.0) and c.h(q, 8) > 0.2:
					stones.append([p.x, p.y, 0.7, 0.8 + 0.8 * c.h(q, 9), 0.5, -a + PI * 0.5])
		"dance":
			king = Vector2(0.0, -1.6)
			var n := 15 + int(float(u.call(5)) * 4.0)
			var way := 1.0 if float(u.call(6)) < 0.5 else -1.0
			for q in range(0, n):
				var t := float(q) / float(n)                                 # from the outermost, knee high, inwards
				var a := PI * 0.5 + way * (0.28 + t * TAU * 1.45)
				var p := Vector2(cos(a), sin(a)) * lerpf(9.4, 3.0, pow(t, 0.8)) + king * t
				if absf(p.x) < 1.3 and p.y > 0.4:
					continue
				stones.append([p.x, p.y, 0.6 + 0.5 * t, 0.7 + 2.6 * t * t + 0.4 * c.h(q, 4), 0.45 * slab + 0.15 * t, -a + 0.5 * way])
		"avenue":
			king = Vector2(0.0, -3.4)
			_bank(c, 9.0, king)
			for q in 9:
				var a := -PI * 0.5 + float(q) * TAU / 9.0 + 0.35
				var p := king + Vector2(cos(a), sin(a)) * 4.6
				if absf(p.x) > 1.4 or p.y < 0.0:
					stones.append([p.x, p.y, 0.9, 1.1 + 0.8 * c.h(q, 9), 0.6 * slab, -a + PI * 0.5])
			for q in 4:
				for side: float in [-1.0, 1.0]:
					stones.append([side * (1.9 + 0.12 * q), 3.0 + 2.1 * q, 0.85, 2.7 - 0.35 * q + 0.5 * c.h(q, int(side) + 5), 0.55 * slab, PI * 0.5 + 0.2 * side])
	_turf(c, king, stones, form)
	var hurt := 0
	for q in stones.size():
		var st: Array = stones[q]
		var at := Vector2(st[0], st[1])
		if c.h(q, 41) < falls and form != "dance" and float(st[3]) > 1.2 and hurt < 4:      # it lies where it fell, outwards
			hurt += 1
			var out := atan2(at.y, at.x)
			var g := float(c.ground_m(at.x, at.y))
			L.rock(c, tn, Vector3(c.vi(at.x), g + float(st[4]) * 2.6, c.vk(at.y)), Vector3(float(st[3]) * 3.6, float(st[4]) * 3.6, float(st[2]) * 4.0), L.lie(-out + 0.5 * (c.h(q, 42) - 0.5)), {"salt": q, "dark": 0.1})
			_moss_on(c, at.x, at.y, 1.0)
			continue
		var lean := (c.h(q, 43) - 0.35) * (0.1 + 0.16 * old)
		L.menhir(c, tn, at.x, at.y, Vector3(st[2], st[3], st[4]), st[5], lean, c.h(q, 44) * TAU, {"slant": 0.5 * (c.h(q, 45) - 0.5), "taper": 0.15 + 0.3 * c.h(q, 46), "dark": 0.12 * c.h(q, 47)})
		if c.h(q, 48) < 0.5:
			L.tuft(c, at.x + 0.6, at.y + 0.3, 4)
	_king(c, spec, tn, king, king_h, slab, ruin)
	_rest(c, spec, tn, king, form)


## Pairs of uprights with a third across, in a horseshoe open to the front; one of them has let its lintel go.
static func _gates(c: PoiCanvas, tn: PackedInt32Array, falls: float, u: Callable) -> void:
	var gone := int(float(u.call(7)) * 6.0)
	for q in 5:
		var a := -PI * 0.5 + (float(q) - 2.0) * 0.86
		var mid := Vector2(cos(a), sin(a)) * 6.3
		var along := Vector2(-sin(a), cos(a))
		var h := 3.9 - 0.45 * absf(float(q) - 2.0)
		var down := q == gone or c.h(q, 51) < falls
		for s: float in [-1.0, 1.0]:
			var p := mid + along * s * 0.95
			if down and s > 0.0:
				L.rock(c, tn, Vector3(c.vi(p.x * 1.2), float(c.ground_m(p.x * 1.2, p.y * 1.2)) + 2.0, c.vk(p.y * 1.2)), Vector3(h * 3.8, 3.4, 5.0), L.lie(-a), {"salt": q, "dark": 0.1})
				_moss_on(c, p.x * 1.2, p.y * 1.2, 1.1)
				continue
			L.menhir(c, tn, p.x, p.y, Vector3(1.05, h, 0.7), -a + PI * 0.5, 0.0, 0.0, {"taper": 0.12, "slant": 0.0})
		if not down:
			var g := float(c.ground_m(mid.x, mid.y))
			L.rock(c, tn, Vector3(c.vi(mid.x), g + h * 8.0 + 2.0, c.vk(mid.y)), Vector3(12.5, 3.4, 4.2), L.lie(-a + PI * 0.5, 0.02), {"salt": q + 70, "rough": 0.25})


## A low bank round the whole, open to the front, a shallow worn ditch in it.
static func _bank(c: PoiCanvas, r: float, mid: Vector2) -> void:
	var tn := L.tones(c, "ground")
	var so := L.tones(c, "soil")
	for k in range(3, c.sz - 3):
		for i in range(3, c.sx - 3):
			var x := float(i - c.cx) * 0.125
			var z := float(k - c.cz) * 0.125
			var d := Vector2(x, z - mid.y * 0.5).length()
			var hh := 1.0 - absf(d - r + 0.6) / 1.5
			if hh > 0.0 and (z < 0.0 or absf(x) > 2.6):
				var g := c.ground_at(i, k)
				var t := int(hh * 6.0 + VoxelVolume.value_noise(i * 0.1, k * 0.1, c.seed_v) * 1.4)
				if t > 0:
					var v := L.tone(tn, VoxelVolume.value_noise(i * 0.07, k * 0.07, c.seed_v + 2))
					c.vol.fill_column(i, k, g, g + t - 1, v)
					c.raise(i, k, g + t)
			elif d < r - 2.0 and d > r - 2.9 and VoxelVolume.value_noise(i * 0.2, k * 0.2, c.seed_v + 4) > 0.45:
				L.ground_id(c, i, k, L.tone(so, c.h(i / 3, k / 3)))


## The grass inside lies flat, all one way round; round it stands the uncut; and every stone's shade lies towards the king.
static func _turf(c: PoiCanvas, king: Vector2, stones: Array, form: String) -> void:
	var so := L.tones(c, "soil")
	var mid := Vector2(0.0, -0.6) if form == "ring" else king + Vector2(0.0, 1.0)
	var r := 4.4 if form == "ring" else 3.2
	for k in range(c.vk(mid.y - r), c.vk(mid.y + r) + 1):
		for i in range(c.vi(mid.x - r), c.vi(mid.x + r) + 1):
			var p := Vector2(float(i - c.cx), float(k - c.cz)) * 0.125 - mid
			var d := p.length()
			if d > r - 0.5 * VoxelVolume.value_noise(i * 0.2, k * 0.2, c.seed_v):
				continue
			var w := fposmod(atan2(p.y, p.x) / TAU * 3.0 + d * 0.9, 1.0)              # three arms wind to the middle
			if w < 0.2 and VoxelVolume.value_noise(i * 0.23, k * 0.23, c.seed_v + 12) > 0.3:
				L.ground_id(c, i, k, so[so.size() - 1])
	for q in 60:                                                                    # the uncut round about
		var a := c.h(q, 61) * TAU
		var p := mid + Vector2(cos(a), sin(a)) * (r + 0.2 + 4.5 * c.h(q, 62) * c.h(q, 63))
		if absf(p.x) > 1.0 or p.y < mid.y:
			L.tuft(c, p.x, p.y, 4)
	var dk := L.tones(c, "ground")[0]
	for st: Array in stones:
		var a := Vector2(st[0], st[1])
		var to := king - a
		var n := int(minf(to.length() * 0.6, 1.2 + float(st[3]) * 1.3) * 8.0)
		var dir := to.normalized()
		var side := Vector2(-dir.y, dir.x)
		for t in range(3, n):
			var f := float(t) / float(n)
			var wide := float(st[2]) * 4.0 * (1.0 - 0.6 * f)
			for e in range(-int(wide), int(wide) + 1):
				var p := a * 8.0 + dir * float(t) + side * float(e)
				var i := c.cx + int(roundf(p.x))
				var k := c.cz + int(roundf(p.y))
				if VoxelVolume.value_noise(i * 0.4, k * 0.4, c.seed_v + 14) > f * 1.1 - 0.25:
					L.ground_id(c, i, k, dk)


static func _king(c: PoiCanvas, spec: Dictionary, tn: PackedInt32Array, at: Vector2, h: float, slab: float, ruin: bool) -> void:
	var w := 1.7
	var d := 0.75 * maxf(slab, 0.9)
	var made: String = ["blade", "holed", "hooded", "twins"][L.pick(c.seed_v, 9, 4)]
	var o := {"taper": 0.42, "slant": 0.35, "rough": 0.3}
	if made == "holed":
		w = 2.1
		o = {"taper": 0.1, "slant": -0.2, "rough": 0.3}
	elif made == "hooded":
		o = {"taper": 0.5, "slant": 0.0, "rough": 0.3}
	L.menhir(c, tn, at.x, at.y, Vector3(w, h, d), 0.0, 0.03, PI * 0.5, o)
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var g := c.ground_at(i, k)
	match made:
		"holed":                                                                    # one sees the sky through it
			for t in range(-9, 10):
				c.vol.fill_blob(Vector3(i, g + h * 6.0, k + t), Vector3(3.8, 3.8, 1.0), PackedInt32Array([0]), 0.0)
		"hooded":                                                                   # a head bent under a cowl, or so they say
			L.rock(c, tn, Vector3(i, g + h * 6.9, k + 1), Vector3(5.0, 7.5, 4.6), L.lie(0.0, 0.22, PI * 0.5), {"salt": 9, "rough": 0.2, "taper": 0.45, "slant": 0.0})
			L.mark(c, c.ids("dark")[0], i - 1, g + int(h * 6.9) + 1, k + 14, 0, -1)
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(-1, 1)]:
				L.mark(c, c.ids("dark")[0], i + q.x, g + int(h * 6.5) + q.y, k + 14, 0, -1)
		"twins":                                                                    # a lesser one leans on its shoulder
			L.menhir(c, tn, at.x + 1.15, at.y - 0.3, Vector3(0.9, h * 0.72, 0.6), 0.3, 0.12, PI, {"dark": 0.1})
	if ruin:                                                                        # split down from the head
		c.clear(i - 1, g + int(h * 5.0), k - 8, i, c.sy - 2, k + 8)
	var front := k + 11
	var cut := L.cut_id(c, tn)
	L.spiral(c, cut, i, g + (25 if made != "hooded" else 22), front, 0, -1, 4.6, 2.4) if made != "holed" else null
	if c.h(3, 77) < 0.6 and made != "hooded":
		L.spiral(c, cut, i, g + 34 if made != "holed" else g + 24, front, 0, -1, 2.8, 1.6)
	for q in 5:
		L.mark(c, cut, i - 4 + q * 2, g + 18 + int(c.h(q, 78) * 2.0), front, 0, -1)
	var hx := at.x
	var hz := at.y + d * 0.5 + 0.95
	var glow := c.ids("glow")
	var pale := L.tones(c, "bone")
	L.hand(c, pale[0], i - 5, g + 6, front, 0, -1)                                  # hands before his, long dried
	L.hand(c, pale[0], i + 4, g + 5, front, 0, -1)
	var m := L.seat_marks(spec)
	var gifts: Array = ["skull", "bowl", "jar", "bread", "doll", "candle", "coins", "candle"]
	var n := 3 + int(c.h(9, 5) * 3.0) if not m["forsaken"] else 1
	for q in n:
		var side := -1.0 if q % 2 == 0 else 1.0
		L.gift(c, gifts[(q + int(c.h(2, 6) * 8.0)) % gifts.size()], hx + side * (0.45 + 0.35 * float(q / 2)), at.y + d * 0.5 + 0.35 + 0.15 * c.h(q, 7))
	if PoiBody.did(spec, "ritual"):
		L.hand(c, glow[0], i, g + 12, front, 0, -1)
		for q in 9:
			var a := PI * (0.06 + 0.11 * float(q))
			L.gift(c, "candle_lit" if q % 2 == 0 else "flowers", hx + cos(a) * 1.5, at.y + d * 0.5 + 0.1 + sin(a) * 1.3)
		c.light(Vector3(at.x, 1.4, at.y + d * 0.5 + 0.5), Color("#9ad0ff"), 1.0, 5.0)
	elif m["tended"]:
		for q in 4:
			L.gift(c, "flowers", hx - 0.9 + 0.6 * q, at.y + d * 0.5 + 0.4)
	if c.h(8, 8) < 0.45 and not ruin:
		for q in 2:
			L.band(c, c.ids("cloth")[0], i, g + int(h * 4.4) + q, k, 9)
	L.hook(c, "act:ritual", hx, hz, PI)


## A long stone that fell before there was anybody to see it: a seat.
static func _rest(c: PoiCanvas, spec: Dictionary, tn: PackedInt32Array, king: Vector2, form: String) -> void:
	var side := 1.0 if c.h(5, 55) < 0.5 else -1.0
	var at := Vector2(side * 2.7, 0.6 if form != "avenue" else 0.2)
	var g := float(c.ground_m(at.x, at.y))
	L.rock(c, tn, Vector3(c.vi(at.x), g + 0.5, c.vk(at.y)), Vector3(10.0, 3.6, 4.0), L.lie(PI * 0.5 + 0.35 * side), {"salt": 5, "rough": 0.25})
	_moss_on(c, at.x, at.y - 0.8, 0.5)
	if PoiBody.did(spec, "rest"):
		L.sat_here(c, at.x - side * 1.15, at.y - 0.9)
	L.hook(c, "act:rest", at.x - side * 1.0, at.y + 0.3, -side * PI * 0.5)


static func _moss_on(c: PoiCanvas, x: float, z: float, r: float) -> void:
	var tn := L.tones(c, "moss")
	if not L.grassy(c):
		return
	for k in range(c.vk(z - r), c.vk(z + r) + 1):
		for i in range(c.vi(x - r), c.vi(x + r) + 1):
			var t := c.vol.get_column_top(i, k)
			if t >= c.ground_at(i, k) and VoxelVolume.value_noise(i * 0.25, k * 0.25, c.seed_v + 6) > 0.5:
				c.vol.set_voxel(i, t, k, L.tone(tn, c.h(i / 2, k / 2)))
