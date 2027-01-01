extends RefCounted
## What stands beside the windlass and what comes up in it, in each people's own tale of the shut mine (data: `lies`, `brings`), and what their
## ways of working it want: a bell rope, a loop for the shoulder, stones and a basket. `done`: 0 open, 1 the first end, 2 the other.


static func draw(f: PoiFine, what: String, done: int) -> void:
	match what:
		"bench":
			_bench(f, done)
		"stakes":
			_stakes(f, done)
		"trestle":
			_trestle(f, done)
		"weights":
			_weights(f, done)
		"salt":
			_salt(f, done)
		"pillar":
			_pillar(f, done)
		"felt_roof":
			_felt_roof(f, done)
		"gate":
			_gate(f, done)
		"three_posts":
			_three_posts(f, done)


static func _bowl(f: PoiFine, at: Vector3, full: bool, over := false) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.13, 0.08), Vector2(0.115, 0.08), Vector2(0.0, 0.025)]), 14, "plank", 1.5, 1.0,
		Transform3D(Basis(Vector3.RIGHT, PI if over else 0.0), at + Vector3(0.0, 0.08 if over else 0.0, 0.0)))
	if full:
		f.lathe(PackedVector2Array([Vector2(0.1, 0.055), Vector2(0.05, 0.075), Vector2(0.0, 0.08)]), 10, "straw", 1.2, 1.0, Transform3D(Basis.IDENTITY, at))


static func _ring(f: PoiFine, mid: Vector3, r: float, thick: float, role: String, tone: float, turn := Basis.IDENTITY) -> void:
	for q in 14:
		var a0 := TAU * float(q) / 14.0
		var a1 := TAU * float(q + 1) / 14.0
		f.pole(mid + turn * Vector3(cos(a0) * r, 0.0, sin(a0) * r), mid + turn * Vector3(cos(a1) * r, 0.0, sin(a1) * r), thick, thick, role, tone, 6)


## A table for two, a bench on each side: one bowl, full of dust. The one end: two bowls, both full. The other: a round shield over the one place.
static func _bench(f: PoiFine, done: int) -> void:
	f.box(Vector3(0.0, 0.62, 0.0), Vector3(1.1, 0.07, 0.5), "plank", 1.3)
	for x: float in [-0.42, 0.42]:
		f.box(Vector3(x, 0.28, 0.0), Vector3(0.08, 0.64, 0.4), "timber", 1.2)
	for z: float in [-0.55, 0.55]:
		f.box(Vector3(0.0, 0.34, z), Vector3(1.0, 0.06, 0.22), "plank", 1.15)
		for x: float in [-0.38, 0.38]:
			f.box(Vector3(x, 0.14, z), Vector3(0.07, 0.38, 0.16), "timber", 1.1)
	f.pole(Vector3(0.62, -0.1, -0.5), Vector3(0.66, 1.5, -0.5), 0.045, 0.035, "timber", 1.1, 7)       # the post the horn hangs from
	var was := Vector3(0.66, 1.34, -0.44)
	for q in 7:                                                # ... one that called to war and to dinner alike
		var a := float(q + 1) / 7.0
		var p := Vector3(0.66 - 0.42 * a, 1.34 - 0.2 * sin(a * PI * 0.8), -0.44)
		f.pole(was, p, 0.02 + 0.045 * (a - 0.14), 0.02 + 0.045 * a, "bone", 1.1, 9)
		was = p
	_bowl(f, Vector3(-0.2, 0.655, 0.12), done == 1)
	if done == 1:
		_bowl(f, Vector3(0.2, 0.655, -0.12), true)
		for x: float in [-0.38, 0.4]:
			f.box(Vector3(x, 0.668, 0.0), Vector3(0.05, 0.014, 0.2), "bone", 1.1, Basis(Vector3.UP, 0.4))
	elif done == 2:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.41, 0.03), Vector2(0.38, 0.05), Vector2(0.1, 0.09), Vector2(0.09, 0.14), Vector2(0.0, 0.17)]), 18, "cloth", 1.3, 1.0,
			Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.0, 0.5, 0.82)), func(u: float, _v: float) -> float: return 1.35 if int(u * 8.0) % 2 == 0 else 0.7)


## Two stakes, each with a strip of its own clan's plaid, and a row of stones between them: so far and no farther. The one end: a plaid folded
## over each. The other: the stones are gone, and one rope of two plaids hangs from stake to stake.
static func _stakes(f: PoiFine, done: int) -> void:
	var tops: Array[Vector3] = [Vector3(-0.75, 1.35, 0.0), Vector3(0.75, 1.35, 0.0)]
	var roles: Array[String] = ["cloth", "leaf"]
	for s in 2:
		var top := tops[s]
		f.pole(Vector3(top.x * 1.1, -0.2, 0.0), top, 0.05, 0.04, "timber", 1.15, 7)
		if done == 1:
			f.cloth(7, 9, func(u: float, v: float) -> Vector3: return top + Vector3((u - 0.5) * 0.5, 0.05 - absf(v - 0.5) * 1.3, signf(v - 0.5) * (0.06 + 0.05 * absf(v - 0.5))),
				func(u: float, v: float) -> String: return "bone" if int(u * 7.0) % 3 == 1 or int(v * 9.0) % 4 == 1 else roles[s])
		elif done == 0:
			f.cloth(3, 6, func(u: float, v: float) -> Vector3: return top + Vector3((u - 0.5) * 0.14, -0.08 - v * 0.5, 0.06 + 0.04 * sin(v * 5.0)),
				func(_u: float, v: float) -> String: return "bone" if int(v * 6.0) % 3 == 1 else roles[s])
	if done == 2:
		_plaid_rope(f, tops[0], tops[1], 0.55)
		return
	for q in 5:
		f.box(Vector3(0.0, 0.1, -0.6 + 0.3 * float(q)), Vector3(0.26 - 0.03 * float(q % 2), 0.26 + 0.05 * float(q % 3), 0.24), "stone", 1.5 + 0.1 * float(q % 3), Basis(Vector3.UP, float(q) * 1.3), 0.75)


## Two plaids twisted to one rope, a large knot where the one goes into the other.
static func _plaid_rope(f: PoiFine, from: Vector3, to: Vector3, sag: float) -> void:
	var was := from
	for q in 12:
		var u := float(q + 1) / 12.0
		var p := from.lerp(to, u) - Vector3(0.0, sag * 4.0 * u * (1.0 - u), 0.0)
		f.pole(was, p, 0.05 + 0.012 * float(q % 2), 0.056, ("cloth" if q < 6 else "leaf") if q % 3 != 1 else "bone", 1.25, 8)
		was = p
	f.lathe(PackedVector2Array([Vector2(0.0, -0.1), Vector2(0.09, -0.07), Vector2(0.12, 0.0), Vector2(0.09, 0.07), Vector2(0.0, 0.1)]), 9, "cloth", 1.35, 1.0, Transform3D(Basis(Vector3.BACK, 0.4), from.lerp(to, 0.5) - Vector3(0.0, sag, 0.0)))


## A trestle under sacking, and a tarred board with a slot. The one end: what they had thrown down stands on it in a row, washed. The other: a
## flat stone on a chest, and a saucer of coppers.
static func _trestle(f: PoiFine, done: int) -> void:
	f.box(Vector3(0.0, 0.66, 0.0), Vector3(1.5, 0.06, 0.55), "plank", 1.15)
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.25, 0.25]:
			f.pole(Vector3(x, -0.05, z * 1.3), Vector3(x, 0.66, z * 0.3), 0.03, 0.03, "timber", 1.1, 6)
	if done == 0:
		f.cloth(10, 7, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.62, 0.71 - 1.1 * pow(absf(v - 0.5) * 1.15, 2.4), (v - 0.5) * 0.74),
			func(_u: float, _v: float) -> String: return "canvas")
	elif done == 1:
		_wooden_leg(f, Vector3(-0.58, 0.69, 0.02))
		f.box(Vector3(-0.25, 0.73, 0.0), Vector3(0.26, 0.08, 0.34), "hide", 1.5, Basis(Vector3.UP, 0.2))       # the other set of books
		f.box(Vector3(-0.25, 0.775, 0.0), Vector3(0.24, 0.012, 0.32), "bone", 1.2, Basis(Vector3.UP, 0.2))
		_cradle(f, Vector3(0.18, 0.7, 0.0), 0.75)
		_ring(f, Vector3(0.52, 0.71, 0.12), 0.05, 0.012, "gold", 1.4)                                         # theme-lint: ok (a palette role of PoiStyle)
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.1, 0.12), Vector2(0.05, 0.24), Vector2(0.065, 0.3), Vector2(0.0, 0.3)]), 12, "roof", 1.2, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.62, 0.69, -0.08)))
	else:
		f.box(Vector3(0.0, 0.84, 0.0), Vector3(0.8, 0.3, 0.42), "plank", 0.95)
		for x: float in [-0.3, 0.3]:
			f.box(Vector3(x, 0.84, 0.0), Vector3(0.05, 0.32, 0.44), "iron", 1.2)
		f.box(Vector3(0.0, 1.05, 0.0), Vector3(0.6, 0.13, 0.36), "stone", 1.6, Basis(Vector3.UP, 0.15), 0.9)
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.11, 0.03), Vector2(0.0, 0.015)]), 12, "bone", 1.1, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.6, 0.69, 0.1)))
		for q in 4:
			f.box(Vector3(0.57 + 0.03 * float(q % 3), 0.715 + 0.008 * float(q), 0.09 + 0.02 * float(q % 2)), Vector3(0.035, 0.008, 0.035), "gold", 1.0, Basis(Vector3.UP, float(q)))      # theme-lint: ok (a palette role of PoiStyle)


static func _wooden_leg(f: PoiFine, at: Vector3) -> void:
	f.pole(at, at + Vector3(0.0, 0.32, 0.0), 0.02, 0.035, "timber", 1.5, 8)
	f.lathe(PackedVector2Array([Vector2(0.035, 0.3), Vector2(0.075, 0.36), Vector2(0.085, 0.5), Vector2(0.07, 0.5), Vector2(0.0, 0.38)]), 12, "hide", 1.5, 1.0, Transform3D(Basis.IDENTITY, at))


static func _cradle(f: PoiFine, at: Vector3, k: float) -> void:
	for x: float in [-0.13, 0.13]:
		f.box(at + Vector3(x, 0.14, 0.0) * k, Vector3(0.025, 0.18, 0.44) * k, "plank", 1.5, Basis(Vector3.BACK, -x * 1.6))
	for z: float in [-0.22, 0.22]:
		f.box(at + Vector3(0.0, 0.16 if z > 0.0 else 0.22, z) * k, Vector3(0.3, 0.2 if z > 0.0 else 0.34, 0.025) * k, "plank", 1.4)
		f.box(at + Vector3(0.0, 0.02, z * 0.8) * k, Vector3(0.38, 0.035, 0.04) * k, "timber", 1.3)
	f.box(at + Vector3(0.0, 0.1, 0.0) * k, Vector3(0.22, 0.06, 0.4) * k, "canvas", 1.1)


## The public weights on their stone step, from large to small, each with its stamp. The one end: a man of ore sits beside them with a wreath on.
## The other: the largest is in two halves, and hollow, and a tall stack of tablets stands by.
static func _weights(f: PoiFine, done: int) -> void:
	f.box(Vector3(0.0, 0.1, 0.0), Vector3(1.5, 0.3, 0.6), "stone", 1.6)
	f.box(Vector3(-0.1, 0.32, -0.08), Vector3(1.2, 0.16, 0.36), "stone", 1.7)
	for i in 5:
		var r := 0.15 - 0.024 * float(i)
		var at := Vector3(-0.54 + 0.25 * float(i) - 0.012 * float(i * i), 0.4, -0.06)
		if i == 0 and done == 2:
			for s: float in [-1.0, 1.0]:
				f.lathe(PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.1, 0.04), Vector2(0.13, 0.13), Vector2(r, 0.13), Vector2(r * 1.05, 0.04), Vector2(r * 0.9, 0.0), Vector2(0.0, 0.0)]), 14, "gold", 1.2, 1.0,      # theme-lint: ok (a palette role of PoiStyle)
					Transform3D(Basis(Vector3.RIGHT, 0.9), at + Vector3(0.14 * s, 0.03, 0.26 if s > 0.0 else 0.22)))
			continue
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.9, 0.0), Vector2(r * 1.05, r * 0.3), Vector2(r, r * 1.5), Vector2(r * 0.3, r * 1.8), Vector2(r * 0.3, r * 2.3), Vector2(0.0, r * 2.4)]), 14, "gold", 1.15, 1.0, Transform3D(Basis.IDENTITY, at))      # theme-lint: ok (a palette role of PoiStyle)
	if done == 1:
		var was := f.t
		f.t = f.t * Transform3D(Basis.IDENTITY, Vector3(0.45, 0.25, 0.1))
		_ore_man(f)
		for q in 10:
			var a := TAU * float(q) / 10.0
			f.box(Vector3(cos(a) * 0.1, 0.66, 0.02 + sin(a) * 0.1), Vector3(0.07, 0.04, 0.03), "leaf", 1.5, Basis(Vector3.UP, -a + 1.2))
		f.t = was
	elif done == 2:
		for q in 13:
			f.box(Vector3(0.55, 0.28 + 0.055 * float(q), 0.05), Vector3(0.3, 0.045, 0.24), "timber" if q % 2 == 0 else "straw", 1.6, Basis(Vector3.UP, 0.05 * float((q * 7) % 5 - 2)))


## A man sitting, hewn of ore, with glints in him, and his sandals on.
static func _ore_man(f: PoiFine) -> void:
	f.box(Vector3(0.0, 0.1, 0.0), Vector3(0.26, 0.2, 0.24), "stone", 1.15)
	f.box(Vector3(0.0, 0.34, -0.02), Vector3(0.27, 0.32, 0.17), "stone", 1.25, Basis.IDENTITY, 0.88)
	f.box(Vector3(0.0, 0.59, 0.01), Vector3(0.14, 0.17, 0.15), "stone", 1.35, Basis.IDENTITY, 0.85)
	f.box(Vector3(0.0, 0.58, 0.095), Vector3(0.03, 0.05, 0.03), "stone", 1.5)
	for x: float in [-0.08, 0.08]:
		f.box(Vector3(x, 0.2, 0.16), Vector3(0.1, 0.1, 0.26), "stone", 1.2)
		f.box(Vector3(x, 0.07, 0.28), Vector3(0.09, 0.2, 0.09), "stone", 1.1)
		f.box(Vector3(x, -0.01, 0.32), Vector3(0.1, 0.04, 0.17), "stone", 1.5)
		f.box(Vector3(x * 2.0, 0.33, 0.06), Vector3(0.07, 0.24, 0.08), "stone", 1.2, Basis(Vector3.RIGHT, -0.5))
	for q in 12:
		f.box(Vector3(-0.1 + 0.07 * float(q % 4), 0.2 + 0.1 * float(q / 4), 0.085 + 0.005 * float(q % 3)), Vector3(0.022, 0.016, 0.02), "iron", 2.2, Basis(Vector3.UP, float(q)))


## White blocks laid up like a wall, one for every so many loaves, and a basket on a cord. The one end: the basket is upside down on it, a cushion
## and a cup beside. The other: a small oven, lit.
static func _salt(f: PoiFine, done: int) -> void:
	for y in 4:
		for q in 6 - y:
			f.box(Vector3(-0.62 + 0.21 * float(q) + 0.1 * float(y), 0.09 + 0.17 * float(y), -0.22), Vector3(0.2, 0.16, 0.24), "bone", 1.35 + 0.08 * float((q * 3 + y) % 4), Basis(Vector3.UP, 0.06 * float((q + y) % 3 - 1)))
	if done == 1:
		f.box(Vector3(-0.1, 0.07, 0.35), Vector3(0.62, 0.13, 0.5), "cloth", 1.4, Basis(Vector3.UP, 0.1), 0.85)
		f.box(Vector3(-0.1, 0.14, 0.35), Vector3(0.36, 0.02, 0.28), "straw", 1.3, Basis(Vector3.UP, 0.1))
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.06, 0.1), Vector2(0.05, 0.1), Vector2(0.0, 0.03)]), 10, "iron", 1.8, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.42, 0.0, 0.42)))
		_basket_of(f, Vector3(0.45, 0.42, -0.22), true)
	elif done == 2:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.38, 0.0), Vector2(0.4, 0.22), Vector2(0.28, 0.46), Vector2(0.1, 0.56), Vector2(0.0, 0.57)]), 14, "straw", 1.15, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.3, 0.0, 0.35)))
		f.box(Vector3(0.3, 0.15, 0.7), Vector3(0.26, 0.24, 0.1), "dark", 1.0)
		for q in 4:
			f.box(Vector3(0.22 + 0.055 * float(q), 0.07, 0.755), Vector3(0.05, 0.05 + 0.02 * float(q % 2), 0.02), "ember", 1.4)
		_basket_of(f, Vector3(-0.4, 0.0, 0.35), false)
	else:
		_basket_of(f, Vector3(0.1, 0.0, 0.35), false)
		f.box(Vector3(0.1, 0.012, 0.35), Vector3(0.05, 0.02, 0.05), "straw", 1.4)
	f.pole(Vector3(0.66, 0.02, 0.2), Vector3(0.9, 0.02, 0.5), 0.012, 0.012, "rope", 1.1, 5)


static func _basket_of(f: PoiFine, at: Vector3, over: bool) -> void:
	var x := Transform3D(Basis(Vector3.RIGHT, PI if over else 0.0), at + Vector3(0.0, 0.17 if over else 0.0, 0.0))
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.19, 0.17), Vector2(0.17, 0.17), Vector2(0.11, 0.03), Vector2(0.0, 0.03)]), 14, "straw", 1.1, 1.0, x, func(u: float, v: float) -> float: return 1.15 if (int(u * 14.0) + int(v * 6.0)) % 2 == 0 else 0.85)


## A pillar of dark stone with names cut round it, one under another, and gold rubbed in. The one end: the topmost is hewn off and a new one cut in,
## bright. The other: a small pair of boots at its foot, and a mug.
static func _pillar(f: PoiFine, done: int) -> void:
	f.box(Vector3(0.0, 0.06, 0.0), Vector3(0.7, 0.26, 0.7), "stone", 0.95)
	f.box(Vector3(0.0, 0.9, 0.0), Vector3(0.46, 1.5, 0.46), "stone", 1.05, Basis.IDENTITY, 0.94)
	f.box(Vector3(0.0, 1.68, 0.0), Vector3(0.58, 0.14, 0.58), "stone", 1.2)
	for y in 9:
		var at_y := 1.5 - 0.145 * float(y)
		if y == 1 and done == 1:
			f.box(Vector3(0.0, at_y, 0.222), Vector3(0.39, 0.12, 0.03), "stone", 1.8)
			for q in 6:
				f.box(Vector3(-0.15 + 0.06 * float(q), at_y, 0.24), Vector3(0.016, 0.085 - 0.03 * float(q % 2), 0.012), "ember", 1.5, Basis(Vector3.BACK, 0.3 * float(q % 3 - 1)))
			continue
		for q in 5 + (y * 5) % 3:
			f.box(Vector3(-0.17 + 0.055 * float(q), at_y, 0.226), Vector3(0.014, 0.075 - 0.025 * float((q + y) % 2), 0.014), "gold", 1.15, Basis(Vector3.BACK, 0.3 * float((q * 2 + y) % 3 - 1)))      # theme-lint: ok (a palette role of PoiStyle)
	if done == 2:
		for x: float in [-0.1, 0.1]:
			_boot(f, Vector3(x + 0.1, 0.0, 0.55), 0.8)
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.16), Vector2(0.06, 0.16), Vector2(0.0, 0.1)]), 12, "iron", 1.5, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.0, 0.5)))
		f.lathe(PackedVector2Array([Vector2(0.06, 0.15), Vector2(0.04, 0.19), Vector2(0.0, 0.2)]), 10, "bone", 1.3, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.0, 0.5)))


static func _boot(f: PoiFine, at: Vector3, k: float) -> void:
	f.box(at + Vector3(0.0, 0.045, 0.06) * k, Vector3(0.13, 0.1, 0.34) * k, "hide", 1.35, Basis.IDENTITY, 0.85)
	f.box(at + Vector3(0.0, 0.01, 0.06) * k, Vector3(0.14, 0.03, 0.36) * k, "timber", 1.0)
	f.lathe(PackedVector2Array([Vector2(0.07, 0.08), Vector2(0.075, 0.34), Vector2(0.06, 0.34), Vector2(0.0, 0.2)]), 10, "hide", 1.5, 1.0, Transform3D(Basis.from_scale(Vector3.ONE * k), at + Vector3(0.0, 0.0, -0.05) * k))
	f.box(at + Vector3(0.0, 0.33, -0.05) * k, Vector3(0.09, 0.07, 0.09) * k, "canvas", 1.2, Basis(Vector3.UP, 0.4))


## A low roof of felt on four sticks, over nothing but a trodden place: so that one is not seen from above. The one end: rolled up and tied. The
## other: it still stands, with a lantern under it, and the grass before it is full of hoofs.
static func _felt_roof(f: PoiFine, done: int) -> void:
	f.lathe(PackedVector2Array([Vector2(0.6, 0.0), Vector2(0.45, 0.02), Vector2(0.0, 0.025)]), 14, "path", 1.3)
	if done == 1:
		f.pole(Vector3(-0.6, 0.15, 0.1), Vector3(0.6, 0.15, -0.05), 0.15, 0.14, "canvas", 1.3, 12)
		for x: float in [-0.3, 0.3]:
			f.pole(Vector3(x, 0.14, 0.03), Vector3(x + 0.05, 0.14, 0.03), 0.158, 0.158, "rope", 1.0, 12)
		for q in 4:
			f.pole(Vector3(-0.5, 0.03 + 0.04 * float(q % 2), 0.42 + 0.06 * float(q)), Vector3(0.55, 0.03, 0.45 + 0.05 * float(q)), 0.022, 0.02, "timber", 1.2, 6)
		return
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.5, 0.5]:
			f.pole(Vector3(x, -0.1, z), Vector3(x * 0.96, 0.95, z * 0.96), 0.03, 0.025, "timber", 1.15, 6)
	f.cloth(10, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.7, 0.98 - 0.16 * sin(u * PI) * sin(v * PI) - 0.1 * pow(absf(u - 0.5) * 2.0, 4.0), (v - 0.5) * 1.3),
		func(u: float, v: float) -> String: return "cloth" if absf(u - 0.5) > 0.43 or absf(v - 0.5) > 0.42 else "canvas")
	if done == 2:
		f.box(Vector3(0.1, 0.16, 0.0), Vector3(0.13, 0.2, 0.13), "lamp", 1.4)
		f.box(Vector3(0.1, 0.29, 0.0), Vector3(0.18, 0.05, 0.18), "iron", 1.3, Basis.IDENTITY, 0.5)
		for q in 7:
			_ring(f, Vector3(-0.6 + 0.24 * float(q), 0.01, 0.78 + 0.12 * float(q % 2)), 0.06, 0.016, "path", 0.7)


## A garden gate with nothing on either side, a pair of slippers before it, and on it a small sign: on its green side. The one end: on its red. The
## other: green still, and a second, smaller one hung under it.
static func _gate(f: PoiFine, done: int) -> void:
	for x: float in [-0.55, 0.55]:
		f.pole(Vector3(x, -0.2, 0.0), Vector3(x * 1.05, 1.25, 0.0), 0.06, 0.05, "timber", 1.15, 7)
		f.lathe(PackedVector2Array([Vector2(0.0, 1.22), Vector2(0.08, 1.24), Vector2(0.05, 1.34), Vector2(0.0, 1.36)]), 8, "timber", 1.3, 1.0, Transform3D(Basis.IDENTITY, Vector3(x * 1.05, 0.0, 0.0)))
	var open := Transform3D(Basis(Vector3.UP, -1.1 if done == 1 else 0.0), Vector3(-0.5, 0.0, 0.0))
	for q in 6:
		var x := 0.1 + 0.16 * float(q)
		f.box(open * Vector3(x, 0.52 + 0.05 * sin(float(q) * 1.9), 0.0), Vector3(0.09, 0.86, 0.03), "plank", 1.35 + 0.08 * float(q % 3), open.basis)
	for y: float in [0.28, 0.72]:
		f.box(open * Vector3(0.5, y, -0.03), Vector3(0.96, 0.07, 0.03), "timber", 1.2, open.basis)
	var role := "blood" if done == 1 else "leaf"
	f.box(open * Vector3(0.5, 0.78, 0.05), Vector3(0.44, 0.22, 0.03), role, 1.9, open.basis)
	f.box(open * Vector3(0.5, 0.78, 0.067), Vector3(0.38, 0.16, 0.01), "bone", 1.3, open.basis)
	for q in 4:
		f.box(open * Vector3(0.38 + 0.08 * float(q), 0.78, 0.075), Vector3(0.05, 0.1 - 0.03 * float(q % 2), 0.01), role, 1.5, open.basis)
	f.pole(open * Vector3(0.34, 0.88, 0.05), open * Vector3(0.5, 1.02, 0.04), 0.008, 0.008, "iron", 2.0, 4)
	f.pole(open * Vector3(0.66, 0.88, 0.05), open * Vector3(0.5, 1.02, 0.04), 0.008, 0.008, "iron", 2.0, 4)
	if done == 2:
		f.box(Vector3(0.0, 0.57, 0.055), Vector3(0.34, 0.12, 0.02), "bone", 1.3, Basis(Vector3.BACK, -0.08))
		for q in 5:
			f.box(Vector3(-0.11 + 0.055 * float(q), 0.57, 0.07), Vector3(0.03, 0.05, 0.01), "dark", 1.0)
	for x: float in [-0.09, 0.09]:
		f.box(Vector3(0.25 + x, 0.04, 0.45), Vector3(0.11, 0.07, 0.27), "cloth", 1.4, Basis(Vector3.UP, x), 0.8)
		f.box(Vector3(0.25 + x, 0.08, 0.38), Vector3(0.07, 0.02, 0.1), "canvas", 1.2, Basis(Vector3.UP, x))


## Three posts with faces, each looking another way. The one end: they look in, at a bundle in yellow under a little roof. The other: they look at
## the shaft, and a yellow ribbon goes round all three.
static func _three_posts(f: PoiFine, done: int) -> void:
	for i in 3:
		var at := Vector3(-0.62 + 0.62 * float(i), 0.0, -0.25 + (0.0 if i == 1 else 0.15))
		var turn := Basis(Vector3.UP, [-1.5, PI, 1.5][i] if done == 0 else ([0.7, 0.0, -0.7][i] if done == 1 else -2.2))
		f.pole(at + Vector3(0.0, -0.15, 0.0), at + Vector3(0.0, 1.0 + 0.14 * float(i % 2), 0.0), 0.11, 0.1, "timber", 1.15, 9)
		var h := at + Vector3(0.0, 1.05 + 0.14 * float(i % 2), 0.0)
		f.box(h, Vector3(0.28, 0.36, 0.26), "timber", 1.4, turn, 0.85)
		f.box(h + turn * Vector3(0.0, 0.1, 0.12), Vector3(0.26, 0.05, 0.06), "timber", 1.0, turn)
		f.box(h + turn * Vector3(0.0, -0.01, 0.14), Vector3(0.05, 0.1, 0.05), "timber", 1.6, turn)
		for x: float in [-0.07, 0.07]:
			f.box(h + turn * Vector3(x, 0.045, 0.125), Vector3(0.06, 0.04, 0.03), "bone", 1.4, turn)
		f.box(h + turn * Vector3(0.0, -0.1, 0.125), Vector3(0.14, 0.035, 0.03), "cloth", 1.4, turn)
		if done == 2:
			f.lathe(PackedVector2Array([Vector2(0.115, 0.78), Vector2(0.125, 0.82), Vector2(0.113, 0.87)]), 12, "straw", 1.6, 1.0, Transform3D(Basis.IDENTITY, at))
			if i < 2:
				var to := at + Vector3(0.62, 0.0, -0.15 + 0.3 * float(i))
				f.cloth(6, 2, func(u: float, v: float) -> Vector3: return at.lerp(to, u) + Vector3(0.0, 0.86 - 0.09 * v - 0.14 * sin(u * PI), 0.11), func(_u: float, _v: float) -> String: return "straw")
	if done == 1:
		for x: float in [-0.3, 0.3]:
			f.pole(Vector3(x, -0.1, 0.35), Vector3(x, 0.52, 0.35), 0.025, 0.022, "timber", 1.3, 6)
		for s: float in [-1.0, 1.0]:
			f.box(Vector3(0.0, 0.6, 0.35 + 0.13 * s), Vector3(0.85, 0.03, 0.34), "straw", 1.0, Basis(Vector3.RIGHT, 0.6 * s))
		var was := f.t
		f.t = f.t * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.4, 0.35))
		_bundle(f)
		f.t = was


## Long bones and a comb, in a cloth that was yellow.
static func _bundle(f: PoiFine) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, -0.26), Vector2(0.09, -0.23), Vector2(0.14, -0.08), Vector2(0.13, 0.1), Vector2(0.08, 0.23), Vector2(0.0, 0.26)]), 12, "straw", 1.3, 0.85, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.54, 0.0)))
	for x: float in [-0.13, 0.12]:
		f.lathe(PackedVector2Array([Vector2(0.11, -0.015), Vector2(0.145, 0.0), Vector2(0.11, 0.015)]), 12, "cloth", 1.5, 0.9, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0.54, 0.0)))
	f.pole(Vector3(0.18, 0.55, 0.04), Vector3(0.34, 0.6, 0.06), 0.018, 0.03, "bone", 1.3, 7)
	f.box(Vector3(0.0, 0.69, 0.03), Vector3(0.16, 0.05, 0.02), "bone", 1.5)
	for q in 6:
		f.box(Vector3(-0.065 + 0.026 * float(q), 0.65, 0.05), Vector3(0.01, 0.06, 0.01), "bone", 1.4)


## What lies in the kibble when it has come up (over its rim: y 0.42).
static func load_of(f: PoiFine, what: String) -> void:
	match what:
		"bowl":                              # scraped clean, a ring of silver in it
			_bowl(f, Vector3(0.0, 0.46, 0.06), false)
			_ring(f, Vector3(0.0, 0.53, 0.06), 0.075, 0.014, "iron", 2.3)
			f.box(Vector3(0.0, 0.43, 0.0), Vector3(0.44, 0.04, 0.4), "canvas", 1.1)
		"plaids":
			for q in 3:
				_ring(f, Vector3(0.0, 0.45 + 0.07 * float(q), 0.0), 0.2 - 0.03 * float(q), 0.05, ["leaf", "cloth", "leaf"][q], 1.3)
			f.lathe(PackedVector2Array([Vector2(0.0, -0.09), Vector2(0.09, -0.06), Vector2(0.11, 0.0), Vector2(0.09, 0.06), Vector2(0.0, 0.09)]), 9, "bone", 1.1, 1.0, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0.0, 0.66, 0.05)))
		"net":
			_wooden_leg(f, Vector3(-0.17, 0.34, 0.0))
			_cradle(f, Vector3(0.07, 0.42, 0.0), 0.8)
			for q in 7:
				var a := TAU * float(q) / 7.0
				f.pole(Vector3(cos(a) * 0.35, 0.4, sin(a) * 0.35), Vector3(cos(a + 0.9) * 0.1, 0.86, sin(a + 0.9) * 0.1), 0.01, 0.01, "rope", 1.3, 4)
				f.pole(Vector3(cos(a) * 0.35, 0.4, sin(a) * 0.35), Vector3(cos(a - 0.9) * 0.1, 0.86, sin(a - 0.9) * 0.1), 0.01, 0.01, "rope", 1.3, 4)
		"ore_man":
			var was := f.t
			f.t = f.t * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.36, -0.04))
			_ore_man(f)
			f.t = was
		"loaf":
			f.box(Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.04, 0.42), "bone", 1.5)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.2, 0.06), Vector2(0.13, 0.13), Vector2(0.0, 0.15)]), 12, "straw", 0.85, 0.85, Transform3D(Basis(Vector3.BACK, 0.1), Vector3(0.0, 0.46, 0.03)))
			for s: float in [-0.06, 0.02, 0.09]:
				f.box(Vector3(s, 0.6, 0.04), Vector3(0.02, 0.02, 0.2), "bone", 1.5, Basis(Vector3.UP, 0.4))
		"boots":
			_boot(f, Vector3(-0.1, 0.44, -0.04), 0.85)
			_boot(f, Vector3(0.1, 0.44, -0.02), 0.85)
			f.pole(Vector3(-0.24, 0.47, 0.2), Vector3(0.22, 0.5, 0.2), 0.016, 0.016, "timber", 1.4, 6)
			f.box(Vector3(0.23, 0.5, 0.2), Vector3(0.1, 0.1, 0.17), "iron", 1.7)
		"blue_rag":
			f.cloth(8, 8, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.66, 0.52 + 0.05 * sin(u * 8.0) - 0.34 * pow(maxf(v - 0.45, 0.0) * 1.8, 2.0), -0.14 + 0.52 * v), func(u: float, _v: float) -> String: return "water" if int(u * 8.0) % 3 != 1 else "bone")
			f.pole(Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.62, 0.02), 0.03, 0.015, "straw", 1.2, 6)
		"sign":
			f.box(Vector3(0.0, 0.58, 0.08), Vector3(0.44, 0.24, 0.03), "leaf", 1.9, Basis(Vector3.RIGHT, -0.3))
			f.box(Vector3(0.0, 0.583, 0.097), Vector3(0.38, 0.18, 0.012), "bone", 1.3, Basis(Vector3.RIGHT, -0.3))
			for q in 4:
				f.box(Vector3(-0.12 + 0.08 * float(q), 0.583, 0.106), Vector3(0.05, 0.11 - 0.03 * float(q % 2), 0.012), "leaf", 1.4, Basis(Vector3.RIGHT, -0.3))
			_ring(f, Vector3(0.0, 0.74, 0.02), 0.1, 0.008, "iron", 2.4, Basis(Vector3.RIGHT, 1.3))
		"bundle":
			_bundle(f)


# ------------------------------------------------------------------ what the ways of working want

## The bell's own rope, down to a man's hand, with a red rag in it.
static func pull(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0.0, 2.05, 0.0), Vector3(0.02, 0.85, -0.05), 0.017, 0.02, "rope", 1.3, 6)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.8), Vector2(0.05, 0.83), Vector2(0.04, 0.95), Vector2(0.0, 0.98)]), 8, "cloth", 1.5, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.02, 0.0, -0.05)))
	f.cloth(3, 4, func(u: float, v: float) -> Vector3: return Vector3(0.02 + (u - 0.5) * 0.12, 1.2 - 0.26 * v, -0.02 + 0.03 * sin(v * 5.0)), func(_u: float, _v: float) -> String: return "cloth")


## A wide loop at the rope's end, for a shoulder, as it lies when nobody is in it.
static func loop(f: PoiFine, _more: Dictionary) -> void:
	_ring(f, Vector3(0.0, 0.05, 0.1), 0.28, 0.024, "rope", 1.3)
	f.pole(Vector3(0.0, 0.05, -0.18), Vector3(0.05, 0.05, -0.55), 0.024, 0.024, "rope", 1.3, 6)
	f.cloth(3, 3, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.2, 0.09 + 0.02 * sin(v * 6.0), 0.3 + 0.16 * v), func(_u: float, _v: float) -> String: return "cloth")


## One metre of rope along -z, to be drawn out as long as it has to be.
static func line(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), 0.024, 0.024, "rope", 1.3, 6)


static func heap(f: PoiFine, more: Dictionary) -> void:
	var big := bool(more["big"])
	var n := 7 if big else 16
	for i in n:
		var a := float(i) * 2.4
		var r := (0.3 if big else 0.26) * sqrt(float(i % (5 if big else 10)) / (5.0 if big else 10.0))
		var s := (0.3 if big else 0.14) + 0.03 * float(i % 3)
		f.box(Vector3(cos(a) * r, s * 0.4 + (s * 0.75 if i >= (5 if big else 10) else 0.0), sin(a) * r), Vector3(s, s * 0.8, s * 0.9), "stone", 1.5 + 0.1 * float(i % 4), Basis(Vector3.UP, a), 0.82)


## A wicker basket on the rope, and the stones that are in it: `n` small ones' weight.
static func basket(f: PoiFine, more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.27, 0.24), Vector2(0.24, 0.24), Vector2(0.18, 0.04), Vector2(0.0, 0.04)]), 14, "straw", 1.1, 1.0, Transform3D.IDENTITY, func(u: float, v: float) -> float: return 1.15 if (int(u * 14.0) + int(v * 8.0)) % 2 == 0 else 0.8)
	for q in 3:
		var a := TAU * float(q) / 3.0
		f.pole(Vector3(cos(a) * 0.24, 0.23, sin(a) * 0.24), Vector3(0.0, 0.6, 0.0), 0.012, 0.012, "rope", 1.3, 5)
	for i in int(more["n"]):
		var a := float(i) * 2.4
		f.box(Vector3(cos(a) * 0.09, 0.1 + 0.06 * float(i / 3), sin(a) * 0.09), Vector3(0.15, 0.12, 0.14), "stone", 1.6 + 0.1 * float(i % 3), Basis(Vector3.UP, a), 0.85)
