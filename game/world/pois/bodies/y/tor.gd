extends RefCounted
## The granite tor: great worn blocks of the land's rock lying one on another where the soil has gone from round them. A cleft worn
## into steps leads up its front to the block on top, where one sits; beside the seat a pan of rain and a small cairn.
##   plan    from the seed: a `pile`, narrowing to its seat; `towers`, two stacks with the seat in the saddle between; a `wring`, broad slabs
##           balanced on a thin neck beside it; a `logan`, a low whale of rock with a boulder on it that rocks in the wind
##   card    ritual: on the top block (a stone more on the cairn, the pan full of sky, a feather); rest: under the overhang at its foot
##   beast   a crow that has the highest place

const L := preload("res://world/pois/bodies/y/land_shapes.gd")
const TREAD := 1.5                       # voxels a step is deep; a riser is one


static func plan(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(s, n, 43)
	var form: String = ["pile", "towers", "wring", "logan"][L.pick(s, 9, 4)]
	var high := int({"pile": 46.0, "towers": 38.0, "wring": 40.0, "logan": 28.0}[form] + 6.0 * float(u.call(3)))
	return {"form": form, "side": 1.0 if float(u.call(2)) < 0.5 else -1.0, "u": float(u.call(4)), "v": float(u.call(5)), "h": high,
		"z0": 5.4, "zt": 5.4 - float(high) * TREAD * 0.125}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var tn := L.tones(c, "rubble")
	var side: float = p["side"]
	var hs := float(p["h"]) * 0.125
	var zt: float = p["zt"]
	var g := float(c.ground_m(0.0, 0.0))
	var form: String = p["form"]
	# The body of it: courses of slabs, each set back from the one below, joints open where the frost has been.
	var y := -0.8
	var n := 0
	while y < hs - 0.1:
		var t := clampf(y / hs, 0.0, 1.0)
		var hv := minf(1.0 + 0.7 * c.h(n, 1), hs - y)
		if hs - y - hv < 0.5:
			hv = hs - y
		var front := lerpf(4.9, zt + 1.6, t)                                             # follows the steps up
		var back := lerpf(zt - 4.2, zt - 1.7, t * t)
		var wide := lerpf(6.4, 2.6, t) if form != "logan" else lerpf(7.6, 4.2, t)
		if form == "towers":
			wide = 6.6
			back = lerpf(zt - 3.0, zt - 1.9, t)
		if form == "pile":
			wide = lerpf(5.6, 1.9, t)
		var parts := 3 if wide > 5.0 else 2
		var off := 1.3 * (c.h(n, 10) - 0.5) * (1.0 - 0.6 * t)
		for q in parts:
			var f := (float(q) + 0.5) / float(parts) * 2.0 - 1.0
			var w := wide / float(parts) * (1.12 + 0.2 * c.h(n, q, 2))
			var x := off + f * wide + 0.4 * (c.h(n, q, 3) - 0.5)
			var fr := front - 2.2 * absf(f) * c.h(n, q, 4)
			var bk := back + 1.4 * absf(f) * c.h(n, q, 5)
			_slab(c, tn, g, x, y, (fr + bk) * 0.5, w, hv, (fr - bk) * 0.5, 0.10 * (c.h(n, q, 6) - 0.5), n * 5 + q)
		y += hv
		n += 1
	match form:
		"pile":
			_stack(c, tn, g, side * 5.0, zt + 0.9, hs * 0.86, 2.2, 21, false)
		"towers":
			_stack(c, tn, g, -4.9, zt - 0.4, hs + 2.0 + p["u"], 2.7, 21, false)
			_stack(c, tn, g, 5.1, zt + 0.5, hs + 0.9 + p["v"] * 1.6, 2.4, 41, false)
		"wring":
			_stack(c, tn, g, side * 5.3, zt + 0.4, hs + 2.3, 2.2, 21, true)
			_stack(c, tn, g, -side * 5.4, zt + 0.2, hs * 0.55, 2.0, 41, false)
		"logan":
			_slab(c, tn, g, side * 2.9, hs - 0.1, zt - 0.2, 0.9, 0.5, 0.8, 0.0, 61)
	if L.grassy(c):
		L.crown_turf(c, c.gy + 6, 0.33)
	_steps(c, p, tn)
	_round(c, p, tn)
	_top(c, spec, p, tn, g)
	_foot(c, spec, p, tn)
	


static func _slab(c: PoiCanvas, tn: PackedInt32Array, g: float, x: float, y: float, z: float, hx: float, hv: float, hz: float, yaw: float, salt: int) -> void:
	L.rock(c, tn, Vector3(float(c.cx) + x * 8.0, g + (y + hv * 0.5) * 8.0, float(c.cz) + z * 8.0), Vector3(hx * 8.0, hv * 4.0 + 0.6, hz * 8.0), L.lie(yaw, 0.03 * (c.h(salt, 8) - 0.5), salt),
		{"q": 2, "salt": salt * 3, "rough": 0.35, "dark": 0.12 * c.h(salt, 9)})


## A stack of its own: slabs one on another, each its own way round; `wring`: broad above, a thin neck below.
static func _stack(c: PoiCanvas, tn: PackedInt32Array, g: float, x: float, z: float, high: float, r: float, salt: int, wring: bool) -> void:
	var y := -0.8
	var n := 0
	while y < high - 0.4:
		var t := clampf(y / high, 0.0, 1.0)
		var hv := 0.8 + 0.8 * c.h(salt, n, 1)
		var rr := r * (1.0 - 0.35 * t) * (0.85 + 0.35 * c.h(salt, n, 2))
		if wring:
			rr = r * ([1.0, 0.8, 0.5, 0.55, 0.85, 1.15, 1.2, 0.95, 0.7][mini(int(t * 8.9), 8)])
		_slab(c, tn, g, x + 0.45 * (c.h(salt, n, 3) - 0.5), y, z + 0.45 * (c.h(salt, n, 4) - 0.5), rr, hv, rr * (0.75 + 0.3 * c.h(salt, n, 5)), 1.2 * (c.h(salt, n, 6) - 0.5), salt + n)
		y += hv - 0.06
		n += 1


## The cleft and its steps: one voxel up, one to three on, a ledge now and then; no two as wide, and it winds a little.
static func _steps(c: PoiCanvas, p: Dictionary, tn: PackedInt32Array) -> void:
	var low := L.low(c)
	var h: int = p["h"]
	var g := c.ground_m(0.0, 0.0)
	var k0 := c.vk(p["z0"])
	var ks := c.vk(p["zt"])
	# How deep each is: ledges where the blocks lie, steeper between; all together they end at the seat.
	var deep := PackedFloat32Array()
	var sum := 0.0
	for s in h:
		var d := (4.0 + 3.0 * c.h(s, 13)) if (s + int(p["u"] * 7.0)) % 9 == 8 else 1.0 + 0.9 * c.h(s, 14)
		deep.append(d)
		sum += d - 1.0
	var give := (float(k0 - ks) - float(h)) / sum                                  # one voxel each at the least
	# Where the land before it lies lower than its middle, the steps go on down to it.
	var from := mini(c.ground_m(0.0, float(p["z0"]) + 0.6) - g, 0)
	var at := float(k0) - float(from) * TREAD
	for s in range(from, h + 1):
		var ka := int(at)
		if s < h:
			at -= TREAD if s < 0 else 1.0 + (deep[s] - 1.0) * give
		var kb := int(at) + 1 if s < h else c.vk(float(p["zt"]) - 1.3)
		var wind := int(roundf(2.4 * sin(float(s) * 0.21 + float(p["v"]) * 6.0) * minf(float(h - s) / 8.0, 1.0)))
		var wl := 5 - wind + int(3.4 * VoxelVolume.value_noise(float(s) * 0.17, 3.0, c.seed_v)) + s % 2
		var wr := 5 + wind + int(3.4 * VoxelVolume.value_noise(float(s) * 0.17, 8.0, c.seed_v)) + (s / 2) % 2
		if s == h:
			wl = 9
			wr = 9
		if kb > ka:
			continue
		c.clear(c.cx - wl, g + s, kb, c.cx + wr, c.sy - 3, ka)
		var q := c.cx - wl                                                             # each of two or three stones
		while q <= c.cx + wr:
			var e := mini(q + 4 + int(c.h(s / 3, q, 15) * 6.0), c.cx + wr)
			c.vol.fill_box(Vector3i(q, maxi(g + s - 14, low), kb), Vector3i(e, g + s - 1, ka), L.tone(tn, 0.25 + 0.6 * c.h(s / 3, q, 16)))
			q = e + 1


static func _round(c: PoiCanvas, p: Dictionary, tn: PackedInt32Array) -> void:
	L.path(c, L.tones(c, "path"), [Vector2(0.2, 8.2), Vector2(0.0, 5.5)], 1.0)
	for q in 14:                                                                       # clitter: what the frost has thrown down
		var a := c.h(q, 71) * TAU
		var d := 6.6 + 1.9 * c.h(q, 72)
		var x := cos(a) * d
		var z := sin(a) * d
		if absf(x) < 1.5 and z > 0.0:
			continue
		var r := 0.35 + 0.5 * c.h(q, 73)
		L.rock(c, tn, Vector3(c.vi(x), float(c.ground_m(x, z)) + r * 1.5, c.vk(z)), Vector3(r * 10.0, r * 5.0, r * 7.0), L.lie(c.h(q, 74) * PI, 0.3 * c.h(q, 75), q), {"salt": q + 90})
		if q % 2 == 0:
			L.tuft(c, x + 0.9, z + 0.5, 5)


static func _top(c: PoiCanvas, spec: Dictionary, p: Dictionary, tn: PackedInt32Array, g0: float) -> void:
	var side: float = p["side"]
	var g := int(g0) + int(p["h"])
	var zt: float = p["zt"]
	var kz := c.vk(zt - 0.4)
	# The pan: rain has stood here so long that it has made itself a bowl.
	var px := c.cx - int(side * 13.0)
	for i in range(px - 4, px + 5):
		for k in range(kz - 3, kz + 4):
			if pow(float(i - px) / 4.4, 2.0) + pow(float(k - kz) / 3.4, 2.0) < 1.0 and c.vol.get_voxel(i, g - 2, k) != 0:
				c.clear(i, g - 1, k, i, g + 14, k)
				c.vol.set_voxel(i, g - 2, k, c.ids("water")[0])
	# The seat, two hands high, its top worn hollow, and the cairn at its end.
	L.rock(c, tn, Vector3(c.cx, float(g) + 1.0, c.vk(zt - 1.55)), Vector3(11.0, 3.4, 4.0), Basis(), {"salt": 81, "rough": 0.2})
	var done := PoiBody.did(spec, "ritual")
	var ci := c.cx + int(side * 7.0)
	var ck := c.vk(zt - 1.4)
	var y := L.top_at(c, ci, ck)
	var n := 3 + int(c.h(3, 82) * 3.0) + (2 if done else 0)
	if String(spec["state"]) == "ruined":
		n = 1
	for q in n:
		var r := maxi(3 - q / 2, 1)
		c.vol.fill_box(Vector3i(ci - r + q % 2, y, ck - r + (q + 1) % 2), Vector3i(ci + r - 1 + q % 2, y + 1, ck + r - 1), tn[(q * 2) % tn.size()] if q < n - 2 or not done else L.tones(c, "bone")[1])
		y += 2
	if done:
		c.fill("feather", ci, y, ck, ci, y + 4, ck)
		c.fill("feather", ci + 1, y + 2, ck, ci + 1, y + 3, ck)
		for q in 5:
			L.gift(c, "flowers", -side * (0.4 + 0.2 * float(q % 3)), zt - 1.6 + 0.1 * float(q))
	c.hook("act:ritual", Vector3(0.0, float(g - c.gy) * 0.125, zt - 0.55), 0.0)
	# The crow has the highest place there is.
	var best := Vector3i(c.cx, 0, c.cz)
	for k in range(8, c.sz - 8, 5):
		for i in range(8, c.sx - 8, 5):
			var t := c.vol.get_column_top(i, k)
			if t > best.y and (absi(i - c.cx) > 8 or k < kz - 12) and c.vol.get_voxel(i + 1, t, k) != 0 and c.vol.get_voxel(i, t, k + 1) != 0:
				best = Vector3i(i, t, k)
	c.hook("beast:crow", c.at_m(best.x, best.y + 1, best.z), side)
	c.fill("feather", best.x + 2, best.y + 1, best.z, best.x + 2, best.y + 1, best.z)


## Its foot: a roof of rock on the lee side, dry ferns under it where many have slept; bones farther in, from another guest.
static func _foot(c: PoiCanvas, spec: Dictionary, p: Dictionary, tn: PackedInt32Array) -> void:
	var side := -float(p["side"])
	var x := side * 4.6
	var z := 6.2
	var g := float(c.ground_m(x, z))
	_slab(c, tn, g, x + side * 1.55, -0.3, z - 0.9, 0.55, 2.4, 0.9, 0.2, 91)
	_slab(c, tn, g, x + side * 0.1, 1.95, z - 1.1, 1.9, 0.7, 1.35, 0.1 * side, 92)
	c.clear(c.vi(x - 0.8), int(g), c.vk(z - 1.2), c.vi(x + 0.8), int(g) + 14, c.vk(z + 0.6))
	var st := L.tones(c, "straw")
	for q in 26:
		var a := x + (c.h(q, 93) - 0.5) * 1.5
		var b := z - 0.7 + (c.h(q, 94) - 0.5) * 0.9
		c.vol.set_voxel(c.vi(a), c.ground_at(c.vi(a), c.vk(b)), c.vk(b), st[q % st.size()])
	if String(c.gore) != "off":
		c.fill("bone", c.vi(x + side * 0.9), int(g), c.vk(z - 0.9), c.vi(x + side * 0.9) + 1, int(g) + 1, c.vk(z - 0.9))
	if PoiBody.did(spec, "rest"):
		L.sat_here(c, x - side * 0.3, z + 0.75)
	L.hook(c, "act:rest", x, z - 0.1, 0.0, Vector2(-side * 0.6, 0.8))


# ------------------------------------------------------------------ the logan stone, which rocks

static func parts(spec: Dictionary) -> Array:
	var p := plan(spec)
	if p["form"] != "logan":
		return []
	return [{"id": "logan", "at": Vector3(float(p["side"]) * 2.9, float(p["h"]) * 0.125 + 0.32 + PoiBody.land_at(spec, 0.0, 0.0), float(p["zt"]) - 0.2), "axis": Vector3(0.3, 0.0, 1.0),
		"half": Vector2(2.2, 1.9), "height": 2.8, "footing": 0.6, "motion": "sway", "amp": 0.022, "rate": 0.9, "solid": true}]


static func draw_part(_id: String, c: PoiCanvas, _spec: Dictionary) -> void:
	var tn := L.tones(c, "rubble")
	L.rock(c, tn, Vector3(c.cx, c.gy + 9.0, c.cz), Vector3(15.5, 9.8, 12.5), Basis(Vector3.UP, 0.4), {"q": 2, "salt": 7, "rough": 0.3})
