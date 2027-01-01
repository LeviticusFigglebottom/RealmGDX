extends RefCounted
## What lies where the hermit's guide takes him, in each people's own tale (data: `lies`). `done`: 0 open, 1 told, 2 kept.


static func draw(f: PoiFine, what: String, done: int) -> void:
	match what:
		"winters":
			_winters(f, done)
		"well_cups":
			_well_cups(f, done)
		"water_mark":
			_water_mark(f, done)
		"tablets":
			_tablets(f, done)
		"dug_well":
			_dug_well(f, done)
		"bridge_link":
			_bridge_link(f, done)
		"saddle":      # theme-lint: ok (a palette role, or the name of a form)
			_saddle(f, done)
		"name_jar":
			_name_jar(f, done)
		"canoe":
			_canoe(f, done)


## An outlaw's stone: three long strokes, and then a great many short ones in rows. Told: one stroke through them all.
static func _winters(f: PoiFine, done: int) -> void:
	f.box(Vector3(0.0, 0.6, 0.0), Vector3(1.1, 1.3, 0.3), "stone", 1.7, Basis(Vector3.RIGHT, -0.06), 0.86)
	for i in 3:
		f.box(Vector3(-0.2 + 0.2 * float(i), 1.0, 0.15), Vector3(0.03, 0.24, 0.02), "dark")
	for i in 26:
		f.box(Vector3(-0.39 + 0.065 * float(i % 13), 0.66 - 0.2 * float(i / 13), 0.165), Vector3(0.018, 0.11, 0.02), "dark", 1.0)
	if done == 1:
		f.box(Vector3(0.0, 0.57, 0.18), Vector3(0.95, 0.035, 0.02), "rust", 1.8, Basis(Vector3.BACK, 0.14))
	elif done == 2:
		f.box(Vector3(0.455, 0.46, 0.165), Vector3(0.018, 0.11, 0.02), "bone", 1.3)
	f.box(Vector3(0.75, 0.07, 0.35), Vector3(0.2, 0.14, 0.17), "stone", 1.15, Basis(Vector3.UP, 0.5))


## A small well in a ring of stones, a flat one beside it and on that two cups, rim to rim. Told: between them stands a jug.
static func _well_cups(f: PoiFine, done: int) -> void:
	for i in 11:
		var a := TAU * float(i) / 11.0
		f.box(Vector3(cos(a) * 0.62, 0.1, sin(a) * 0.62 - 0.35), Vector3(0.34, 0.28, 0.26), "stone", 1.5 + 0.12 * float(i % 4), Basis(Vector3.UP, -a), 0.85)
	f.box(Vector3(0.0, 0.05, -0.35), Vector3(0.95, 0.04, 0.95), "water", 0.9, Basis(Vector3.UP, 0.4))
	f.box(Vector3(0.0, 0.16, 0.75), Vector3(0.95, 0.26, 0.5), "stone", 1.8, Basis(Vector3.UP, 0.08), 0.94)
	for x: float in [-0.12, 0.12]:
		_cup(f, Vector3(x * (1.0 if done != 1 else 2.0), 0.29, 0.75), false)
	if done == 1:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.11, 0.1), Vector2(0.06, 0.22), Vector2(0.075, 0.27), Vector2(0.0, 0.25)]), 12, "roof", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.29, 0.75)))


static func _cup(f: PoiFine, at: Vector3, over: bool) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.06, 0.11), Vector2(0.046, 0.11), Vector2(0.0, 0.03)]), 10, "bone", 0.9, 1.0,
		Transform3D(Basis(Vector3.RIGHT, PI if over else 0.0), at + Vector3(0.0, 0.11 if over else 0.0, 0.0)))


## A tarred post as high as a door with a notch over the height of a man, and below it pairs of clogs. Told: a board with a name.
static func _water_mark(f: PoiFine, done: int) -> void:
	f.pole(Vector3(0.0, -0.3, 0.0), Vector3(0.03, 1.8, 0.0), 0.1, 0.085, "timber", 0.55, 8)
	f.box(Vector3(0.02, 1.62, 0.0), Vector3(0.22, 0.05, 0.22), "bone", 1.1)
	for i in 14:
		var x := -0.95 + 0.145 * float(i)
		var z := 0.42 + 0.12 * sin(float(i) * 2.3)
		var k := 1.0 if i % 3 != 2 else 0.62
		for s: float in [-0.032, 0.032]:
			f.box(Vector3(x + s, 0.05, z), Vector3(0.05, 0.08, 0.2) * k, "straw", 1.05, Basis(Vector3.UP, 0.1 * float(i % 3 - 1)), 0.75)
	if done == 1:
		f.box(Vector3(0.02, 1.2, 0.11), Vector3(0.62, 0.24, 0.04), "plank", 1.1)
		for i in 5:
			f.box(Vector3(-0.2 + 0.1 * float(i), 1.2, 0.135), Vector3(0.05, 0.1 - 0.03 * float(i % 2), 0.01), "dark")


## Wax tablets in stacks as straight as a street, under a slate. Told: the uppermost lies open beside them, one line struck out.
static func _tablets(f: PoiFine, done: int) -> void:
	for s in 5:
		var n := 9 - s
		for i in n:
			f.box(Vector3(-0.72 + 0.36 * float(s), 0.03 + 0.055 * float(i), 0.0), Vector3(0.28, 0.045, 0.36), "timber" if i % 2 == 0 else "straw", 1.6 + 0.08 * float((s + i) % 3), Basis(Vector3.UP, 0.03 * float((i * 7 + s) % 5 - 2)))
	f.box(Vector3(-0.35, 0.58, 0.0), Vector3(1.05, 0.04, 0.5), "stone", 1.2, Basis(Vector3.BACK, -0.1))
	if done == 1:
		f.box(Vector3(0.1, 0.03, 0.62), Vector3(0.56, 0.04, 0.38), "timber", 1.0)
		f.box(Vector3(0.1, 0.055, 0.62), Vector3(0.5, 0.012, 0.32), "straw", 1.1)
		for i in 4:
			f.box(Vector3(0.1, 0.063, 0.52 + 0.07 * float(i)), Vector3(0.4, 0.006, 0.012), "dark" if i != 2 else "cloth", 1.2)
	elif done == 2:
		f.box(Vector3(0.9, 0.03, 0.4), Vector3(0.28, 0.045, 0.36), "plank", 1.25)


## A well dug by one man: a low round wall, three poles over it, a rope. Told: a bucket stands on the wall, full. Kept: a lid lies on it.
static func _dug_well(f: PoiFine, done: int) -> void:
	for y in 3:
		for i in 12:
			var a := TAU * (float(i) + 0.5 * float(y % 2)) / 12.0
			f.box(Vector3(cos(a) * 0.7, 0.1 + 0.19 * float(y), sin(a) * 0.7), Vector3(0.36, 0.18, 0.22), "stone", 0.9 + 0.06 * float((i + y) % 4), Basis(Vector3.UP, -a + PI * 0.5))
	f.box(Vector3(0.0, 0.1, 0.0), Vector3(0.95, 0.06, 0.95), "dark", 1.0, Basis(Vector3.UP, 0.78))
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.3
		f.pole(Vector3(cos(a) * 1.0, -0.1, sin(a) * 1.0), Vector3(cos(a) * 0.04, 1.75, sin(a) * 0.04), 0.035, 0.028, "timber", 1.0, 6)
	f.pole(Vector3(0.0, 1.66, 0.0), Vector3(0.0, 0.2 if done != 2 else 1.1, 0.0), 0.012, 0.012, "rope", 1.0, 5)
	if done == 1:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.14, 0.24), Vector2(0.125, 0.24), Vector2(0.12, 0.19), Vector2(0.0, 0.19)]), 12, "plank", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.57, 0.7)))
		f.box(Vector3(0.0, 0.765, 0.7), Vector3(0.16, 0.01, 0.16), "water", 1.3)
	elif done == 2:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.57), Vector2(0.78, 0.57), Vector2(0.78, 0.63), Vector2(0.0, 0.63)]), 14, "plank", 0.95)


## One link of a great chain, as long as an arm, on a block. Told: it hangs from a bar, where one can strike it. Kept: sacking over it.
static func _bridge_link(f: PoiFine, done: int) -> void:
	f.box(Vector3(0.0, 0.2, 0.0), Vector3(1.0, 0.44, 0.7), "stone", 0.7, Basis.IDENTITY, 0.9)
	var mid := Vector3(0.0, 0.5, 0.0)
	var up := Basis(Vector3.RIGHT, PI * 0.5)
	if done == 1:
		for x: float in [-0.62, 0.62]:
			f.pole(Vector3(x, -0.1, 0.0), Vector3(x * 0.9, 1.75, 0.0), 0.05, 0.04, "timber", 0.9, 7)
		f.pole(Vector3(-0.7, 1.68, 0.0), Vector3(0.7, 1.68, 0.0), 0.04, 0.04, "timber", 1.0, 7)
		mid = Vector3(0.0, 1.18, 0.0)
		up = Basis(Vector3.BACK, PI * 0.5)
		f.pole(Vector3(0.0, 1.68, 0.0), Vector3(0.0, 1.5, 0.0), 0.015, 0.015, "rope", 1.0, 5)
	var was := Vector3.ZERO
	for q in 19:
		var a := TAU * float(q) / 18.0
		var p := mid + up * Vector3(cos(a) * 0.2 + signf(cos(a)) * 0.17, sin(a) * 0.2, 0.0)
		if q > 0:
			f.pole(was, p, 0.055, 0.055, "iron", 1.0 + 0.1 * float(q % 2), 7)      # theme-lint: ok (a palette role, or the name of a form)
		was = p
	if done == 2:
		f.cloth(8, 6, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.15, 0.62 - 0.35 * pow(absf(u - 0.5) * 2.0, 3.0) - 0.3 * pow(absf(v - 0.5) * 2.0, 3.0), (v - 0.5) * 0.85),
			func(_u: float, _v: float) -> String: return "canvas")


## A saddle on a rail, oiled; the grass round it is grazed short. Told: it is gone, the rail is bare but for the cloth.
static func _saddle(f: PoiFine, done: int) -> void:
	for x: float in [-0.5, 0.5]:
		f.pole(Vector3(x, -0.15, 0.0), Vector3(x, 1.0, 0.0), 0.05, 0.045, "timber", 0.9, 7)
	f.pole(Vector3(-0.7, 0.98, 0.0), Vector3(0.7, 0.98, 0.0), 0.045, 0.045, "timber", 1.0, 7)
	f.cloth(7, 7, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.62, 1.04 - absf(v - 0.5) * 0.85, signf(v - 0.5) * minf(absf(v - 0.5) * 0.9, 0.07) + (v - 0.5) * 0.12),
		func(_u: float, v: float) -> String: return "accent" if absf(v - 0.5) > 0.4 else "cloth")
	if done == 1:
		return
	f.box(Vector3(0.0, 1.07, 0.0), Vector3(0.44, 0.09, 0.26), "hide", 1.6, Basis.IDENTITY, 0.8)
	f.box(Vector3(-0.22, 1.18, 0.0), Vector3(0.05, 0.22, 0.2), "timber", 1.2, Basis(Vector3.BACK, 0.2), 0.7)
	f.box(Vector3(0.23, 1.15, 0.0), Vector3(0.05, 0.16, 0.24), "timber", 1.2, Basis(Vector3.BACK, -0.25), 0.8)
	for z: float in [-0.17, 0.17]:
		f.box(Vector3(0.0, 0.9, z), Vector3(0.3, 0.34, 0.03), "hide", 1.5)
		f.pole(Vector3(0.02, 0.76, z * 1.1), Vector3(0.02, 0.5, z * 1.15), 0.008, 0.008, "rope", 1.0, 4)
		f.box(Vector3(0.02, 0.47, z * 1.15), Vector3(0.14, 0.03, 0.07), "iron", 1.2)      # theme-lint: ok (a palette role, or the name of a form)
	if done == 2:
		f.box(Vector3(0.0, 1.2, 0.0), Vector3(0.1, 0.09, 0.1), "straw", 1.2)


## A jar of glass in the roots, tied down with cloth, something small and pale in it. Told: it stands open and empty. Kept: a stone lies on it.
static func _name_jar(f: PoiFine, done: int) -> void:
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.3
		f.pole(Vector3(cos(a) * 0.25, 0.32, sin(a) * 0.25), Vector3(cos(a) * 1.15, -0.05, sin(a) * 1.15), 0.09, 0.03, "bark", 0.9, 6)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.38, 0.0), Vector2(0.34, 0.34), Vector2(0.0, 0.4)]), 9, "bark", 0.85)
	var at := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.0))
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.14, 0.05), Vector2(0.14, 0.24), Vector2(0.09, 0.3), Vector2(0.1, 0.33), Vector2(0.0, 0.33)]), 14, "crystal", 1.0, 1.0, at)
	if done == 1:
		f.box(Vector3(0.35, 0.3, 0.2), Vector3(0.2, 0.01, 0.2), "cloth", 1.1, Basis(Vector3.BACK, 0.2))
		return
	f.box(Vector3(0.0, 0.52, 0.145), Vector3(0.14, 0.09, 0.008), "canvas", 1.2)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, -0.05), Vector2(0.11, 0.02), Vector2(0.0, 0.03)]), 10, "cloth", 1.1, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)))
	if done == 2:
		f.box(Vector3(0.0, 0.81, 0.0), Vector3(0.24, 0.14, 0.2), "stone", 1.0, Basis(Vector3.UP, 0.4), 0.8)


## A canoe on two logs, half hewn, and a row of paddles stuck in the ground, each tied with a red cord. Told: the canoe is done and has its eye.
static func _canoe(f: PoiFine, done: int) -> void:
	for x: float in [-0.6, 0.6]:
		f.pole(Vector3(x, 0.08, -0.45), Vector3(x, 0.08, 0.25), 0.09, 0.09, "bark", 0.9, 7)
	var n := 12
	for i in n:
		var u0 := float(i) / float(n) * 2.0 - 1.0
		var u1 := float(i + 1) / float(n) * 2.0 - 1.0
		var um := (u0 + u1) * 0.5
		var w := 0.3 * (1.0 - um * um * 0.85)
		var lift := 0.2 + 0.28 * um * um * um * um
		f.box(Vector3(um * 1.35, lift, -0.1), Vector3(0.24, 0.12, w * 1.5), "timber", 1.1)
		for z: float in [-1.0, 1.0]:
			if done == 1 or i < 7:
				f.box(Vector3(um * 1.35, lift + 0.15, -0.1 + z * w), Vector3(0.24, 0.24, 0.05), "timber", 1.2 if i % 2 == 0 else 1.12, Basis(Vector3.RIGHT, z * 0.22))
	for i in 9 if done != 2 else 10:
		var x := -1.15 + 0.27 * float(i)
		f.pole(Vector3(x, -0.1, 0.75), Vector3(x + 0.02, 0.85, 0.72), 0.018, 0.016, "timber", 0.8 + 0.05 * float(i), 5)
		f.box(Vector3(x + 0.02, 1.0, 0.72), Vector3(0.13, 0.34, 0.025), "timber", 0.8 + 0.05 * float(i), Basis.IDENTITY, 0.6)
		f.box(Vector3(x + 0.01, 0.72, 0.73), Vector3(0.05, 0.05, 0.05), "cloth", 1.2)
	if done == 1:
		f.box(Vector3(1.1, 0.5, 0.17), Vector3(0.1, 0.08, 0.02), "bone", 1.2)
		f.box(Vector3(1.1, 0.5, 0.182), Vector3(0.04, 0.05, 0.012), "dark")


## What the guide carries on its back, over the middle of it, its head +z (data: guide.carries).
static func load_of(f: PoiFine, what: String) -> void:
	match what:
		"satchel":                           # one on each side, a strap over, a plate of brass
			f.box(Vector3(0.0, 0.02, 0.0), Vector3(0.5, 0.03, 0.12), "hide", 1.3)
			for x: float in [-0.27, 0.27]:
				f.box(Vector3(x, -0.2, 0.0), Vector3(0.12, 0.34, 0.42), "hide", 1.5, Basis.IDENTITY, 0.92)
				f.box(Vector3(x * 1.24, -0.12, 0.0), Vector3(0.02, 0.2, 0.44), "hide", 1.1)
				f.box(Vector3(x * 1.3, -0.16, 0.0), Vector3(0.012, 0.1, 0.18), "gold", 1.3)      # theme-lint: ok (a palette role, or the name of a form)
		"skins":                             # two, full, with their necks tied
			f.box(Vector3(0.0, 0.0, 0.0), Vector3(0.62, 0.04, 0.3), "cloth", 1.1)
			for x: float in [-0.4, 0.4]:
				f.lathe(PackedVector2Array([Vector2(0.0, -0.62), Vector2(0.1, -0.58), Vector2(0.17, -0.36), Vector2(0.13, -0.12), Vector2(0.035, 0.0), Vector2(0.05, 0.05), Vector2(0.0, 0.05)]), 10, "hide", 1.3, 1.3, Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 0.0)))
				f.pole(Vector3(x, -0.01, 0.0), Vector3(x * 0.6, 0.02, 0.0), 0.012, 0.012, "rope", 1.1, 5)
