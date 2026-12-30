extends RefCounted
## The slot canyon: a shoulder of banded rock that water has sawn through, so narrow that one touches both walls. The floor is wet
## sand with pools yet; over one's head hangs what the last flood carried, jammed from wall to wall.
##   plan    from the seed: a `bend`, twice turned and out at the back; a `pot`, the slot opening into a round well with the sky in it; a
##           `fork`, one arm blind, and what was lost lies at its end; a `vault`, bridged over, light falling through three gaps
##   card    ritual: at the first bend (one's own prints in the sand, a hand on either wall, pebbles set up); rest: on the drift log at the mouth
##   wear    how high the last flood stood, what it left

const L := preload("res://world/pois/bodies/y/land_shapes.gd")
const FRONT := 9.4                       # where the rock begins, metres


static func plan(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(s, n, 47)
	var form: String = ["bend", "pot", "fork", "vault"][L.pick(s, 10, 4)]
	var d := 1.0 if float(u.call(2)) < 0.5 else -1.0
	var j := float(u.call(3))
	var way: Array = []                                                        # its legs, the first straight from the mouth
	var arm: Array = []
	var pot := Vector3.ZERO                                                    # x, z, radius
	match form:
		"bend":
			way = [Vector2(0, 13), Vector2(0, 3.6 + j), Vector2(d * (2.9 + 0.6 * j), 0.6), Vector2(d * 2.6, -4.2), Vector2(-d * 0.6, -6.6 - 0.6 * j), Vector2(-d * 0.8, -14.0)]
		"pot":
			way = [Vector2(0, 13), Vector2(0, 4.2 + j), Vector2(d * 2.0, 1.6), Vector2(d * 2.2, -3.2)]
			pot = Vector3(d * 2.2, -3.4 - 0.5 * j, 2.5 + 0.5 * float(u.call(5)))
		"fork":
			way = [Vector2(0, 13), Vector2(0, 3.0 + j), Vector2(d * 3.2, 0.0), Vector2(d * 3.0, -14.0)]
			arm = [Vector2(0, 3.0 + j), Vector2(-d * 2.4, 0.6), Vector2(-d * 2.8, -3.0)]
		"vault":
			way = [Vector2(0, 13), Vector2(0, 2.0 + j), Vector2(-d * 1.9, -0.8), Vector2(-d * 1.6, -14.0)]
	return {"form": form, "d": d, "way": way, "arm": arm, "pot": pot, "high": 7.3 + 1.8 * float(u.call(4)), "less": 1.0 + 2.4 * float(u.call(8)), "lean": 1.2 + 2.2 * float(u.call(9)), "face": 1.0 + 2.4 * float(u.call(10)), "u": float(u.call(6)), "v": float(u.call(7)),
		"flood": 2.0 + 0.9 * float(spec["wear"])}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var tn := L.tones(c, "rubble")
	var t2 := L.tones(c, "stone2") if L.family(c) in ["arid", "hot"] else tn
	var hs: float = p["high"]
	var nx := (c.sx - 8) / 2
	var nz := (c.sz - 8) / 2
	# How far each quarter-metre cell lies from the middle of the slot, once for all layers.
	var far := PackedFloat32Array()
	far.resize(nx * nz)
	var cap := PackedFloat32Array()                                            # ... and how high the rock stands there: one wall the higher, its top in steps
	cap.resize(nx * nz)
	var less: float = p["less"]
	var lower: float = -float(p["d"])
	for b in nz:
		var z := (float(4 + b * 2 + 1 - c.cz)) * 0.125
		for a in nx:
			var q := Vector2(float(4 + a * 2 + 1 - c.cx) * 0.125, z)
			var d := _off(q, p["way"])
			if not (p["arm"] as Array).is_empty():
				d = minf(d, _off(q, p["arm"]) + 0.12)
			far[b * nx + a] = d
			var st := floorf(VoxelVolume.value_noise(float((a / 8) * 8 + 4) * 0.06, float((b / 8) * 8 + 4) * 0.06, c.seed_v + 61) * 3.4) * 0.7
			cap[b * nx + a] = hs - st - (less if q.x * lower > 0.0 else 0.0)
	var pot: Vector3 = p["pot"]
	var low := L.low(c)
	var y := low
	var bed := 0
	while y < c.gy + int(hs * 8.0):
		var hv := 3 + int(c.h(bed, 5) * 3.0) if y >= c.gy else c.gy - low
		var ym := maxf(float(y - c.gy) + float(hv) * 0.5, 0.0) * 0.125
		var t := ym / hs
		var out := c.h(bed, 6) - 0.5
		var soft := clampf((ym - 1.7) / 2.0, 0.0, 1.0)                                      # below a man's head it is worn even and wide
		var ids := t2 if c.h(bed, 7) < 0.3 else tn
		var g0 := c.h(bed, 8)
		var hx := 8.3 - float(p["lean"]) * t * t + 0.35 * out
		var f0 := FRONT - float(p["face"]) * t * t + 0.35 * out
		var b0 := -10.0 + 2.6 * t * t - 0.35 * out
		for b in nz:
			var z := (float(4 + b * 2 + 1 - c.cz)) * 0.125
			var zo := float(4 + (b & ~1) * 2 + 2 - c.cz) * 0.125                                    # what is not the slot goes by half metres
			var n1 := VoxelVolume.value_noise(zo * 0.35, float(bed) * 0.23, c.seed_v)
			var wide := 0.68 + 0.10 * n1 + soft * (0.42 * VoxelVolume.value_noise(zo * 0.4, float(bed) * 0.3, c.seed_v + 3) - 0.22) + 0.05 * out
			if p["form"] == "vault" and t > 0.62 and VoxelVolume.value_noise(z * 0.30, 0.5, c.seed_v + 8) > 0.42 and z < 7.0:
				wide = -1.0                                                                    # roofed
			elif t > 0.7:
				wide += (t - 0.7) * 1.3
			var sway := int(roundf(soft * 3.4 * sin(ym * 1.15 + zo * 0.42 + float(p["u"]) * 6.0)))
			var rag := 1.7 * (VoxelVolume.value_noise(zo * 0.2, float(bed / 3) * 0.36, c.seed_v + 5) - 0.5)
			var rag2 := 1.7 * (VoxelVolume.value_noise(zo * 0.2, float(bed / 3) * 0.36, c.seed_v + 6) - 0.5)
			var tb := ids[clampi(int((g0 * 0.6 + 0.4 * VoxelVolume.value_noise(zo * 0.08, float(bed), c.seed_v + 7)) * ids.size()), 0, ids.size() - 1)]
			var from := -1
			for a in nx + 1:
				var solid := false
				if a < nx and ym < cap[b * nx + a]:
					var x := float(4 + a * 2 + 1 - c.cx) * 0.125
					var xo := float(4 + (a & ~1) * 2 + 2 - c.cx) * 0.125
					var ax := absf(xo)
					var in_x := hx + (rag if xo > 0.0 else rag2) - ax
					var corner := maxf(ax - 4.0, 0.0) * 0.42                                      # its corners are rounded off
					var nose := 1.5 * (VoxelVolume.value_noise(xo * 0.22, float(bed / 3) * 0.3, c.seed_v + 11) - 0.5)
					var in_z := minf(f0 - corner + nose - zo, zo - b0 - corner * 0.8 + nose)
					var d := far[b * nx + clampi(a - sway, 0, nx - 1)]
					solid = in_x > 0.0 and in_z > 0.0 and d > wide
					if solid and pot.z > 0.0:
						var e := Vector2(x - pot.x, z - pot.y).length()
						solid = e > pot.z * (1.0 - 0.18 * t) + 0.3 * out
				if solid and from < 0:
					from = a
				elif not solid and from >= 0:
					c.vol.fill_box(Vector3i(4 + from * 2, y, 4 + b * 2), Vector3i(3 + a * 2, y + hv - 1, 5 + b * 2), tb)
					from = -1
		y += hv
		bed += 1
	if L.grassy(c):
		L.crown_turf(c, c.gy + 14, 0.62)
	L.snow_lies(c, c.gy + 6)
	_floor(c, spec, p)
	_drift(c, spec, p, tn)
	_acts(c, spec, p, tn)


static func _off(q: Vector2, way: Array) -> float:
	var d := INF
	for s in way.size() - 1:
		var a: Vector2 = way[s]
		var ab: Vector2 = way[s + 1] - a
		d = minf(d, (q - a - ab * clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)).length_squared())
	return sqrt(d)


## Wet sand from wall to wall, rippled across, pools where it lies lowest; a fan of it before the mouth.
static func _floor(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var sn := L.tones(c, "sand")
	var wet := L.tones(c, "soil")
	var wa := c.ids("water")
	var pot: Vector3 = p["pot"]
	for k in range(4, c.sz - 5):
		var z := (float(k - c.cz) + 0.5) * 0.125
		for i in range(4, c.sx - 5):
			var x := (float(i - c.cx) + 0.5) * 0.125
			if c.vol.get_voxel(i, c.ground_at(i, k), k) != 0:
				continue
			var q := Vector2(x, z)
			var d := _off(q, p["way"])
			if not (p["arm"] as Array).is_empty():
				d = minf(d, _off(q, p["arm"]))
			var in_v := d < 1.25 and z < FRONT + 0.5
			if z >= FRONT - 0.5:                                                    # the fan
				in_v = absf(x) < 1.1 + (z - FRONT) * 0.55 + 0.8 * VoxelVolume.value_noise(x * 1.2, z * 0.8, c.seed_v)
			if pot.z > 0.0 and q.distance_to(Vector2(pot.x, pot.y)) < pot.z + 0.3:
				in_v = true
			if not in_v:
				continue
			var low := VoxelVolume.value_noise(x * 0.55 + 9.0, z * 0.45, c.seed_v + 21)
			var rip := fposmod(z * 1.6 + 0.5 * sin(x * 2.2) + low, 1.0)
			var id_v := sn[0] if rip < 0.35 else sn[mini(1, sn.size() - 1)]
			if low < 0.34:
				id_v = wa[int(low * 20.0) % wa.size()] if low < 0.24 else wet[0]
			if absf(d) > 1.0 and z < FRONT:
				id_v = wet[0]
			L.ground_id(c, i, k, id_v)


## What the flood left: logs and a wheel jammed between the walls over one's head, a line of silt, combed grass; in the blind arm a pack.
static func _drift(c: PoiCanvas, spec: Dictionary, p: Dictionary, tn: PackedInt32Array) -> void:
	var g := c.ground_m(0.0, 0.0)
	var fl := g + int(float(p["flood"]) * 8.0)
	var way: Array = p["way"]
	var z1: float = (way[1] as Vector2).y
	for q in 5:
		var z := z1 + 1.0 + 1.15 * float(q)
		var k := c.vk(z)
		var y := fl + 2 + int(c.h(q, 31) * 11.0)
		if c.h(q, 32) < 0.3 or z > FRONT - 1.6:
			continue
		var i0 := c.cx
		var i1 := c.cx
		while c.cx - i0 < 16 and c.vol.get_voxel(i0, y, k) == 0:
			i0 -= 1
		while i1 - c.cx < 16 and c.vol.get_voxel(i1, y + 3, k) == 0:
			i1 += 1
		c.beam("deadwood", Vector3(i0 - 1, y, k), Vector3(i1 + 1, y + 3, k + int((c.h(q, 33) - 0.5) * 10.0)), 2)
		for t in 5:                                                               # grass and rags combed over it
			var i := i0 + int(c.h(q, t, 34) * float(i1 - i0))
			var f := float(i - i0) / float(maxi(i1 - i0, 1))
			var yy := y + int(3.0 * f)
			for dy in 1 + int(c.h(q, t, 35) * 5.0):
				if c.vol.get_voxel(i, yy - 1 - dy, k) == 0:
					c.vol.set_voxel(i, yy - 1 - dy, k, c.shade("straw" if t != 2 else "cloth", i, dy))
		if q == 2:                                                                # a cart's wheel, spokes and all
			var ci := (i0 + i1) / 2
			for dy in range(-6, 7):
				for di in range(-6, 7):
					var r := sqrt(float(di * di + dy * dy))
					if r > 4.3 and r < 5.6:
						c.fill("timber", ci + di, y + 7 + dy, k, ci + di, y + 7 + dy, k)
			c.fill("timber", ci, y + 2, k, ci, y + 12, k)
			c.fill("timber", ci - 5, y + 7, k, ci + 5, y + 7, k)
	# The silt line on both walls, as high as the water stood.
	var silt := L.tones(c, "sand")[0]
	for k in range(c.vk(z1 - 1.0), c.vk(FRONT)):
		for s: int in [-1, 1]:
			L.mark(c, silt, c.cx, fl + int(2.0 * VoxelVolume.value_noise(float(k) * 0.08, 1.0, c.seed_v)), k, s, 0, 18)
	if not (p["arm"] as Array).is_empty():
		var e: Vector2 = p["arm"][2]
		var i := c.vi(e.x)
		var k := c.vk(e.y + 0.3)
		var y := c.ground_at(i, k)
		c.fill("hide", i - 2, y, k - 2, i + 2, y + 2, k + 1)                         # a pack, its strap in the sand; one boot
		c.fill("rope", i - 2, y + 3, k - 1, i + 1, y + 3, k - 1)
		c.fill("rope", i + 3, y, k, i + 3, y, k + 4)
		c.fill("timber", i - 1, y, k + 7, i - 1, y + 2, k + 7)
		c.fill("timber", i - 1, y, k + 8, i - 1, y, k + 9)
		if String(c.gore) != "off":
			c.fill("bone", i + 3, y, k + 7, i + 5, y, k + 7)
			c.fill("bone", i + 4, y, k - 3, i + 5, y + 1, k - 2)
		c.hook("lost", c.at_m(i, y, k + 6))


static func _acts(c: PoiCanvas, spec: Dictionary, p: Dictionary, tn: PackedInt32Array) -> void:
	var way: Array = p["way"]
	var one: Vector2 = way[1]
	var g := c.ground_m(one.x, one.y)
	var pale := L.tones(c, "bone")
	var d: float = p["d"]
	for q in 5:                                                                   # hands of others, in ochre and white, along the wall
		L.hand(c, pale[0] if q % 2 == 0 else c.ids("rust")[0], c.cx, g + 9 + int(c.h(q, 41) * 6.0), c.vk(one.y + 1.2 + 0.8 * float(q)), 1 if c.h(q, 42) < 0.5 else -1, 0)
	if PoiBody.did(spec, "ritual"):
		for s: int in [-1, 1]:
			L.hand(c, pale[pale.size() - 1], c.cx, g + 10, c.vk(one.y + 0.4), s, 0)
		var wet := c.ids("dark")[0]
		var z := one.y + 0.4
		var n := 0
		while z < FRONT + 3.0:                                                     # there on one side, back on the other
			var s := 1.0 if n % 2 == 0 else -1.0
			for w: float in [-0.32, 0.32]:
				var i := c.vi(w + 0.13 * s)
				var k := c.vk(z + (0.2 if w > 0.0 else 0.0))
				for t in 3:
					L.ground_id(c, i, k + t, wet)
			z += 0.55
			n += 1
		var on := signf((way[2] as Vector2).x - one.x)                             # against the wall the way turns from: in its middle it shut the canyon
		var i := c.vi(one.x - (on if on != 0.0 else d) * 0.7)
		var k := c.vk(one.y - 0.35)
		for q in 4:
			var r := 2 - q / 2
			c.fill("rubble", i - r, g + q, k - r, i + r - 1, g + q, k + r - 1)
	c.hook("act:ritual", Vector3(one.x, float(g - c.gy) * 0.125, one.y + 0.35), PI)
	for s in range(1, way.size() - 1):
		if s < 3:
			L.hook(c, "way", (way[s] as Vector2).x, (way[s] as Vector2).y)
	var to: Vector2 = way[mini(3, way.size() - 1)]
	if to.y < -10.0:
		to = Vector2(to.x, -5.0) if absf(to.x - (way[2] as Vector2).x) < 0.5 else (way[2] as Vector2).lerp(to, 0.35)
	L.hook(c, "inside", to.x, to.y)
	# The drift log at the mouth, barked and grey, and boulders the water rolled.
	var x := d * 2.7
	var z0 := FRONT + 1.5
	var y := float(c.ground_m(x, z0))
	c.vol.fill_taper(Vector3(c.vi(x - 1.5), y + 1.6, c.vk(z0 + 0.35)), Vector3(c.vi(x + 1.7), y + 1.9, c.vk(z0 - 0.5)), 2.4, 1.9, PackedInt32Array([L.tones(c, "deadwood")[1]]))
	c.vol.fill_taper(Vector3(c.vi(x + 1.0), y + 2.0, c.vk(z0 - 0.3)), Vector3(c.vi(x + 1.9), y + 7.0, c.vk(z0 - 1.0)), 1.0, 0.6, PackedInt32Array([L.tones(c, "deadwood")[2]]))
	for q in 11:
		var bx := (1.6 + 5.8 * c.h(q, 51)) * (1.0 if q % 2 == 0 else -1.0)
		var bz := FRONT + 0.9 + 2.6 * c.h(q, 52)
		var r := 0.25 + 0.5 * c.h(q, 53) * c.h(q, 54)
		if signf(bx) == signf(d) and absf(bx) < 5.0:
			continue
		L.rock(c, tn, Vector3(c.vi(bx), float(c.ground_m(bx, bz)) + r * 2.5, c.vk(bz)), Vector3(r * 10.0, r * 7.0, r * 8.0), L.lie(c.h(q, 55) * PI), {"salt": q + 60, "rough": 0.15})
	for q in 14:
		L.tuft(c, (c.h(q, 56) - 0.5) * 15.0, FRONT + 0.6 + 3.0 * c.h(q, 57), 5) if absf(c.h(q, 56) - 0.5) > 0.14 else null
	if PoiBody.did(spec, "rest"):
		L.sat_here(c, x - d * 0.6, z0 + 1.5)
	L.hook(c, "act:rest", x - d * 0.2, z0 + 0.7, 0.0, Vector2(-d * 0.6, 0.8))
