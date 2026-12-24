extends RefCounted
## The natural arch: a gate of the land's own rock that the sea or the wind cut, bed on bed, with a worn way under it. On its inner
## faces the names of lovers in pairs; before one foot of it what is left of two armies that met here as well.
##   plan    from the seed: a `span`, one bold bow from a heavy shoulder to a slender leg; a `fin`, a long wall with a gate and an eye;
##           a `twin`, two gates of unlike size; a `needle`, a bow thrown from a cliff's foot to a tower that stands alone
##   card    ritual: under the bow (the name stands fresh on the rock, ribbons and petals); rest: on the fallen block in its lee
##   wear    how thin the bow is; ruined: the bow is down, its blocks lie in the gate, and one steps between them

const L := preload("res://world/pois/bodies/y/land_shapes.gd")


static func plan(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(s, n, 41)
	var form: String = ["span", "fin", "twin", "needle"][L.pick(s, 10, 4)]
	return {"form": form, "side": 1.0 if float(u.call(2)) < 0.5 else -1.0, "u": float(u.call(3)), "v": float(u.call(4)), "w": float(u.call(5)),
		"a": {"span": 4.1, "fin": 2.5, "twin": 3.1, "needle": 2.3}[form] + 0.8 * float(u.call(6)),                  # half the gate's width
		"b": {"span": 6.6, "fin": 4.9, "twin": 6.0, "needle": 7.8}[form] + 0.8 * float(u.call(7))}                  # its height


## How high the rock stands at x (metres, already turned to its heavy side), before the gates are cut.
static func _top(p: Dictionary, x: float) -> float:
	var u: float = p["u"]
	match String(p["form"]):
		"span":                                                                    # x > 0 the shoulder, x < 0 the slender leg
			var bow := float(p["b"]) + 1.5 + 0.9 * u - 0.035 * x * x
			if x > 5.0:
				return maxf(bow, 8.2 + 1.6 * u) - maxf(x - 9.0, 0.0) * 1.5
			return bow if x > -7.4 else -1.0
		"fin":
			return 8.6 + 1.6 * u + 1.3 * sin(x * 0.42 + u * 6.0) - maxf(absf(x) - 9.0, 0.0) * 1.7
		"twin":
			return 8.4 + 1.2 * u + 0.9 * sin(x * 0.5 + u * 5.0) - maxf(-x - 8.5, 0.0) * 2.2 - maxf(x - 9.5, 0.0) * 1.6
	if x < -2.0:                                                                   # the needle's own tower, a cap on its neck
		return 12.4 + 0.6 * u if x > -6.4 else -1.0
	return 9.6 + 0.12 * x if x < 6.0 else 10.3 - (x - 6.0) * 0.9


static func _thick(p: Dictionary, x: float, y: float) -> float:
	var t := 1.35 + 0.045 * absf(x) + 0.5 * maxf(1.0 - y / 2.2, 0.0)
	match String(p["form"]):
		"span":
			t += clampf((x - 4.0) * 0.32, 0.0, 1.9)
		"fin":
			t += 0.25
		"needle":
			t = (2.0 if y < 8.2 or y > 10.4 else 1.35) if x < -2.0 else 1.5 + clampf((x - 2.0) * 0.32, 0.0, 2.2) + 0.5 * maxf(1.0 - y / 2.2, 0.0)
	return t


static func _in(p: Dictionary, x: float, y: float, bed: float) -> bool:
	if y > _top(p, x) + bed * 0.5:
		return false
	var a := float(p["a"]) + bed * 0.55
	var b := float(p["b"]) + bed * 0.3
	if y < b and absf(x) < a * pow(maxf(1.0 - pow(y / b, 2.2), 0.0), 0.5):
		return false
	match String(p["form"]):
		"span":
			return x > -7.3 + 0.9 * sin(y * 0.7) * 0.5 - bed * 0.4 or y > 4.0 and x > -7.6
		"fin":                                                                     # an eye high in the wall, through it the sky
			var e := Vector2(x + 6.6, y - 5.9 - float(p["v"]))
			return e.length() > 0.95 + 0.4 * float(p["w"])
		"twin":
			var c2 := -float(p["a"]) - 3.4
			var a2 := 1.75 + 0.4 * float(p["v"])
			var b2 := 4.1 + 0.8 * float(p["w"])
			return not (y < b2 and absf(x - c2) < a2 * pow(maxf(1.0 - pow(y / b2, 2.2), 0.0), 0.5))
		"needle":
			if x < -2.0:
				var half := 1.75 if y < 8.4 else (1.2 if y < 10.6 else 2.0)
				return absf(x + 4.35 + 0.02 * y) < half + bed * 0.35 or (x > -3.2 and y > float(p["b"]) - 0.5 and y < 10.2)
	return true


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var side: float = p["side"]
	var tn := L.tones(c, "rubble")
	var ruin := String(spec["state"]) == "ruined"
	var low := L.low(c)
	var bent := 0.35 + 0.9 * float(p["w"])
	var y := low
	var bed := 0
	while y < c.sy - 4:
		var hv := 3 + int(c.h(bed, 5) * 4.0) if y >= c.gy else c.gy - low                       # the beds, some thick, some thin
		var ym := maxf(float(y - c.gy) + float(hv) * 0.5, 0.0) * 0.125
		var out := c.h(bed, 6) - 0.45                                                             # hard beds stand out, soft ones are eaten
		var grade := c.h(bed, 7)
		var run := []                                                                             # [from, zf, zb, shade]
		for i in range(4, c.sx - 5, 2):
			var x := (float(i - c.cx) + 1.0) * 0.125 * side
			var id_v := 0
			var zf := 0
			var zb := 0
			if _in(p, x, ym, out) and not (ruin and absf(x) < float(p["a"]) + 0.6 and ym > 2.0 + 2.0 * c.h(i / 6, 3)):
				var t := _thick(p, x, ym) + out * 0.5
				var zc := bent * sin(x * 0.27 + float(p["v"]) * 6.0)
				zf = c.cz + int((zc + t + 0.9 * (VoxelVolume.value_noise(float(i) * 0.07, float(bed) * 0.6, c.seed_v) - 0.5)) * 4.0) * 2
				zb = c.cz + int((zc - t - 0.9 * (VoxelVolume.value_noise(float(i) * 0.07, float(bed) * 0.6, c.seed_v + 50) - 0.5)) * 4.0) * 2
				var sh := grade * 0.55 + 0.5 * VoxelVolume.value_noise(float(i) * 0.05, float(bed) * 0.5, c.seed_v + 9)
				if VoxelVolume.value_noise(float(i) * 0.16, 0.5, c.seed_v + 13) > 0.7 and ym > 2.5:       # where the rain runs down
					sh = 0.0
				id_v = L.tone(tn, sh)
			if not run.is_empty() and (id_v != int(run[3]) or zf != int(run[1]) or zb != int(run[2])):
				c.vol.fill_box(Vector3i(run[0], y, maxi(run[2], 4)), Vector3i(i - 1, mini(y + hv - 1, c.sy - 4), mini(run[1], c.sz - 5)), run[3])
				run = []
			if id_v != 0 and run.is_empty():
				run = [i, zf, zb, id_v]
		y += hv
		bed += 1
	if L.grassy(c):
		L.crown_turf(c, c.gy + 30, 0.55)
	_feet(c, p, tn, ruin)
	_memory(c, spec, p)
	_acts(c, spec, p, tn)


## What fell from it, about its feet; the worn way through.
static func _feet(c: PoiCanvas, p: Dictionary, tn: PackedInt32Array, ruin: bool) -> void:
	L.path(c, L.tones(c, "path"), [Vector2(0.4, 7.3), Vector2(-0.2, 4.0), Vector2(0.0, 0.0), Vector2(0.3, -4.0), Vector2(-0.3, -7.2)], 1.5)
	for q in 15:
		var s := -1.0 if q % 2 == 0 else 1.0
		var x := s * (float(p["a"]) + 0.6 + 8.0 * c.h(q, 21) * c.h(q, 22))
		var z := (2.4 + 3.2 * c.h(q, 23)) * (1.0 if c.h(q, 24) < 0.6 else -1.0)
		var r := 0.3 + 0.75 * c.h(q, 25) * c.h(q, 26)
		if absf(x) > 12.8:
			continue
		L.rock(c, tn, Vector3(c.vi(x), float(c.ground_m(x, z)) + r * 2.0, c.vk(z)), Vector3(r * 9.0, r * 6.0, r * 7.0), L.lie(c.h(q, 27) * PI, 0.25 * c.h(q, 28), q), {"salt": q, "dark": 0.1})
	if ruin:
		for q in 7:
			var x := (0.95 + 0.45 * float(q % 3)) * (1.0 if q % 2 == 0 else -1.0) * 1.1
			var z := -1.8 + 0.7 * float(q)
			L.rock(c, tn, Vector3(c.vi(x * 1.3), float(c.ground_m(x, z)) + 3.0, c.vk(z)), Vector3(5.0, 6.0 + 3.0 * c.h(q, 31), 5.0), L.lie(c.h(q, 32) * PI, 0.3, q), {"salt": q + 30})
	for q in 22:
		var x := (c.h(q, 33) - 0.5) * 25.0
		var z := (c.h(q, 34) - 0.5) * 13.0
		if absf(x) > 1.4 and absf(z) > 2.6:
			L.tuft(c, x, z, 5)


## Names in pairs cut in the gate's inner sides, old and older; and the two armies: spears, a helm, a shield, under one shoulder.
static func _memory(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var tn := L.tones(c, "rubble")
	var cut := L.cut_id(c, tn)
	var pale := L.tones(c, "bone")
	for s: int in [-1, 1]:
		for q in 6:
			var y := c.ground_m(0.0, 0.0) + 6 + (q % 3) * 6 + int(c.h(q, s + 2, 41) * 2.0)
			var k := c.cz - 12 + (q / 3) * 13 + int(c.h(q, s + 2, 42) * 4.0)
			var id_v := cut if c.h(q, 43) < 0.7 else pale[0]
			if c.h(q, s + 5, 46) < 0.25:
				continue
			L.rune(c, id_v, c.cx, y, k, s, 0, int(c.h(q, s + 2, 44) * 8.0), 46)            # one, and one
			L.mark(c, id_v, c.cx, y + 1, k + 4, s, 0, 46)
			L.rune(c, id_v, c.cx, y, k + 6, s, 0, int(c.h(q, s + 2, 45) * 8.0), 46)
	var side: float = p["side"]
	var bx := -side * (float(p["a"]) + 1.2)
	var bone := String(c.gore) != "off"
	for q in 6:                                                              # spears that stand yet, and one that does not
		var x := bx - side * 0.55 * float(q) + 0.4 * (c.h(q, 51) - 0.5)
		var z := 3.0 + 1.5 * c.h(q, 52)
		var g := c.ground_m(x, z)
		var i := c.vi(x)
		var k := c.vk(z)
		if absf(x) > 12.5:
			continue
		if q % 3 == 2:
			c.beam("timber", Vector3(i - 7, g, k), Vector3(i + 6, g, k + 5), 1)
			c.fill("rust", i + 7, g, k + 5, i + 9, g, k + 5)
		else:
			var hv := 12 + int(c.h(q, 53) * 8.0)
			c.beam("timber", Vector3(i, g, k), Vector3(i + int(4.0 * (c.h(q, 54) - 0.5)), g + hv, k - 2), 1)
			var t := Vector3(i + int(4.0 * (c.h(q, 54) - 0.5)), g + hv, k - 2)
			c.fill("rust", int(t.x), g + hv, k - 2, int(t.x), g + hv + 2, k - 2)
			if q == 1 or q == 4:                                             # a rag of either colour
				c.fill("cloth" if q == 1 else "canvas", int(t.x) + 1, g + hv - 4, k - 2, int(t.x) + 3, g + hv - 1, k - 2)
	var sx := c.vi(bx - side * 0.9)
	var sz := c.vk(4.7)
	var sg := c.ground_at(sx, sz)
	c.disc("door", sx, sz, 3.3, sg, sg, 1)                                  # a shield, face up, moss at its rim
	c.fill("iron", sx, sg + 1, sz, sx, sg + 1, sz)
	if bone:
		c.fill("rust", sx - 6, sg, sz + 1, sx - 4, sg + 1, sz + 3)
		c.fill("bone", sx - 5, sg, sz + 4, sx - 5, sg, sz + 4)


static func _acts(c: PoiCanvas, spec: Dictionary, p: Dictionary, tn: PackedInt32Array) -> void:
	var side: float = p["side"]
	var g := c.ground_m(0.0, 0.0)
	var m := L.seat_marks(spec)
	# A cord across from leg to leg at the spring of the bow, ribbons on it; more when a name was said.
	var said := PoiBody.did(spec, "ritual")
	if not m["forsaken"]:
		var ye := g + 26
		var i0 := c.cx
		var i1 := c.cx
		while i0 > 4 and c.vol.get_voxel(i0, ye, c.cz) == 0:
			i0 -= 1
		while i1 < c.sx - 5 and c.vol.get_voxel(i1, ye, c.cz) == 0:
			i1 += 1
		if i0 > 5 and i1 < c.sx - 6:
			var prev := ye
			for i in range(i0, i1 + 1):
				var f := float(i - i0) / float(maxi(i1 - i0, 1))
				var yy := ye - int(roundf(10.0 * 4.0 * f * (1.0 - f) * 0.7))
				c.vol.fill_column(i, c.cz, mini(yy, prev), maxi(yy, prev), c.ids("rope")[0])
				prev = yy
				if i % (3 if said else 6) == 1:
					c.vol.fill_column(i, c.cz, yy - 3 - int(c.h(i, 61) * 4.0), yy - 1, c.shade(["cloth", "canvas", "accent"][(i / 3) % 3], i))
	if said:
		var gl := L.tones(c, "bone")
		for s: int in [-1, 1]:                                              # the name, on both sides, as if the rock had heard
			for q in 3:
				L.rune(c, gl[gl.size() - 1], c.cx, g + 11, c.cz - 6 + q * 4, s, 0, int(c.h(q, 62) * 8.0), 46)
				for dz in 3:
					L.mark(c, gl[gl.size() - 1], c.cx, g + 9, c.cz - 6 + q * 4 + dz, s, 0, 46)
		for q in 46:
			var x := (c.h(q, 63) - 0.5) * 3.4
			var z := (c.h(q, 64) - 0.5) * 9.0
			L.ground_id(c, c.vi(x), c.vk(z), c.shade("accent" if q % 3 != 0 else "cloth", q))
		for q in 6:
			L.gift(c, "candle_lit" if q % 2 == 0 else "flowers", (1.35 + 0.2 * c.h(q, 65)) * (1.0 if q < 3 else -1.0), -1.4 + 1.3 * float(q % 3))
		c.light(Vector3(0.0, 1.2, 0.0), Color("#ffd6a0"), 1.2, 6.0)
	L.hook(c, "act:ritual", 0.0, 0.2, PI)
	var x := side * 2.6
	var z := 4.4
	L.rock(c, tn, Vector3(c.vi(x), float(c.ground_m(x, z)) + 0.6, c.vk(z)), Vector3(8.0, 3.6, 4.4), L.lie(0.3 * side), {"salt": 71, "rough": 0.25})
	if PoiBody.did(spec, "rest"):
		L.sat_here(c, x - side * 0.5, z + 1.3)
	L.hook(c, "act:rest", x - side * 0.2, z + 0.75, 0.0, Vector2(-side * 0.4, 0.9))
