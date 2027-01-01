extends RefCounted
## Who stands on the floor about the altar in each people's own tale (data: `figure`), and what the tale needs besides a hood: metres, front +z.

const HOODED := {"plaid": "rust", "plaid_2": "leaf", "cohort": "canvas", "bearer": "canvas", "bird": "leaf"}      # who wears the hood, and its role


static func draw(f: PoiFine, what: String, hood: Callable) -> void:
	if HOODED.has(what):
		hood.call(f, {})
	match what:
		"idol":
			_idol(f)
		"plaid", "plaid_2":                                  # the sash over the shoulder, and no two clans tie it on the same side
			var s := 1.0 if what == "plaid" else -1.0
			for q in 3:
				f.box(Vector3(-0.02 * s, 1.08 + 0.06 * float(q), 0.18 - 0.012 * float(q)), Vector3(0.5, 0.05, 0.03), "bone" if q == 1 else "dark", 1.1, Basis(Vector3.BACK, 0.75 * s))
		"cohort":
			f.box(Vector3(0.0, 0.72, 0.36), Vector3(0.56, 0.92, 0.05), "rust", 1.5, Basis.IDENTITY, 0.97)
			f.box(Vector3(0.0, 0.72, 0.392), Vector3(0.5, 0.05, 0.02), "gold", 1.2)      # theme-lint: ok (a palette role, or the name of a form)
			f.box(Vector3(0.0, 0.72, 0.392), Vector3(0.05, 0.84, 0.02), "gold", 1.2)      # theme-lint: ok (a palette role, or the name of a form)
			f.lathe(PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.09, 0.05), Vector2(0.0, 0.07)]), 12, "iron", 1.5, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.72, 0.39)))      # theme-lint: ok (a palette role, or the name of a form)
			f.pole(Vector3(0.36, 0.0, 0.1), Vector3(0.36, 2.0, 0.1), 0.018, 0.014, "timber", 1.5, 6)
		"bearer":
			f.lathe(PackedVector2Array([Vector2(0.0, 1.76), Vector2(0.1, 1.77), Vector2(0.2, 1.95), Vector2(0.17, 2.1), Vector2(0.08, 2.18), Vector2(0.11, 2.24), Vector2(0.0, 2.22)]), 14, "roof", 1.3)
		"bird":
			f.pole(Vector3(0.0, 1.62, 0.1), Vector3(0.0, 1.47, 0.5), 0.085, 0.015, "accent", 1.5, 8)
			for x: float in [-0.08, 0.08]:
				f.box(Vector3(x, 1.68, 0.15), Vector3(0.06, 0.06, 0.03), "bone", 1.6)
			for q in 7:
				var a := (float(q) - 3.0) * 0.28
				f.blade(PackedVector2Array([Vector2(0.01, 0.0), Vector2(0.045, 0.2), Vector2(0.03, 0.42), Vector2(0.0, 0.5)]), 0.01, "accent" if q % 2 == 0 else "bone", Transform3D(Basis(Vector3.BACK, a), Vector3(sin(-a) * 0.08, 1.72, -0.03)), 1.4)
		"reed":
			_reed(f)
		"founder":
			_founder(f)
		"felt":
			_felt(f)
		"scare":
			_scare(f)


## One of the old gods, hewn out of a pine with an axe, on a pair of runners.
static func _idol(f: PoiFine) -> void:
	for x: float in [-0.24, 0.24]:
		f.pole(Vector3(x, 0.05, -0.42), Vector3(x, 0.05, 0.36), 0.035, 0.035, "timber", 1.2, 6)
		f.pole(Vector3(x, 0.05, 0.36), Vector3(x, 0.2, 0.5), 0.035, 0.02, "timber", 1.2, 6)
	f.box(Vector3(0.0, 0.11, 0.0), Vector3(0.6, 0.06, 0.4), "plank", 1.5)
	f.lathe(PackedVector2Array([Vector2(0.17, 0.14), Vector2(0.16, 1.2), Vector2(0.2, 1.26), Vector2(0.2, 1.72), Vector2(0.14, 1.8), Vector2(0.0, 1.86)]), 9, "timber", 2.2)
	f.box(Vector3(0.0, 1.58, 0.19), Vector3(0.34, 0.05, 0.06), "timber", 1.0)
	f.box(Vector3(0.0, 1.48, 0.2), Vector3(0.05, 0.16, 0.08), "timber", 1.8)
	for x: float in [-0.08, 0.08]:
		f.box(Vector3(x, 1.52, 0.19), Vector3(0.05, 0.035, 0.03), "bone", 1.5)
	for q in 5:                                              # a beard in strokes of the axe
		f.box(Vector3(-0.1 + 0.05 * float(q), 1.28 - 0.05 * float(2 - absi(q - 2)), 0.18), Vector3(0.035, 0.24, 0.05), "timber", 1.1 + 0.15 * float(q % 2))
	f.lathe(PackedVector2Array([Vector2(0.185, 0.8), Vector2(0.2, 0.83), Vector2(0.185, 0.86)]), 12, "gold", 1.3)      # theme-lint: ok (a palette role, or the name of a form)


## A man of reeds, tied at neck, waist and wrists, as tall as a boy; he has clogs on.
static func _reed(f: PoiFine) -> void:
	f.lathe(PackedVector2Array([Vector2(0.28, 0.1), Vector2(0.2, 0.55), Vector2(0.12, 0.85), Vector2(0.19, 1.1), Vector2(0.15, 1.28), Vector2(0.06, 1.34), Vector2(0.13, 1.45), Vector2(0.12, 1.58), Vector2(0.03, 1.66), Vector2(0.1, 1.86), Vector2(0.0, 1.8)]), 11, "straw", 1.25, 0.85)
	for q in 16:
		var a := TAU * float(q) / 16.0
		f.pole(Vector3(cos(a) * 0.17, 0.7, sin(a) * 0.14), Vector3(cos(a) * 0.3, 0.08 + 0.04 * float(q % 3), sin(a) * 0.26), 0.014, 0.006, "straw", 1.0 + 0.2 * float(q % 3), 4)
	f.pole(Vector3(-0.5, 1.12, 0.04), Vector3(0.5, 1.16, 0.04), 0.045, 0.045, "straw", 1.15, 7)
	for y: float in [0.85, 1.34]:
		f.lathe(PackedVector2Array([Vector2(0.125 if y < 1.0 else 0.065, y - 0.025), Vector2(0.14 if y < 1.0 else 0.08, y), Vector2(0.125 if y < 1.0 else 0.065, y + 0.025)]), 10, "rope", 1.5)
	for x: float in [-0.09, 0.09]:
		f.box(Vector3(x, 0.06, 0.1), Vector3(0.1, 0.1, 0.27), "plank", 1.7, Basis.IDENTITY, 0.75)
	f.box(Vector3(0.0, 1.52, 0.115), Vector3(0.1, 0.015, 0.02), "dark")


## A founder of the hall: a block of black stone with a face in it, and his name under that in gold.
static func _founder(f: PoiFine) -> void:
	f.box(Vector3(0.0, 0.5, 0.0), Vector3(0.84, 1.05, 0.84), "stone", 1.1, Basis.IDENTITY, 0.94)
	f.box(Vector3(0.0, 1.08, 0.0), Vector3(0.66, 0.16, 0.66), "stone", 1.25, Basis.IDENTITY, 0.8)
	f.box(Vector3(0.0, 0.8, 0.41), Vector3(0.52, 0.08, 0.07), "stone", 1.6)
	f.box(Vector3(0.0, 0.67, 0.42), Vector3(0.1, 0.24, 0.09), "stone", 1.6)
	for x: float in [-0.14, 0.14]:
		f.box(Vector3(x, 0.71, 0.415), Vector3(0.09, 0.05, 0.03), "ember", 1.0)
	for q in 5:
		f.box(Vector3(-0.2 + 0.1 * float(q), 0.42, 0.42), Vector3(0.075, 0.24 - 0.03 * float(absi(q - 2)), 0.06), "stone", 1.3 + 0.2 * float(q % 2))
		f.box(Vector3(-0.2 + 0.1 * float(q), 0.15, 0.425), Vector3(0.02, 0.11, 0.012), "gold", 1.3, Basis(Vector3.BACK, 0.3 * float(q % 3 - 1)))      # theme-lint: ok (a palette role, or the name of a form)


## A mother of felt, as they hang over the door, but as tall as the door: round, white, with a blue sash and two stitches for eyes.
static func _felt(f: PoiFine) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.36, 0.02), Vector2(0.39, 0.3), Vector2(0.28, 0.85), Vector2(0.17, 1.1), Vector2(0.22, 1.24), Vector2(0.21, 1.44), Vector2(0.12, 1.58), Vector2(0.0, 1.62)]), 16, "canvas", 1.5)
	f.lathe(PackedVector2Array([Vector2(0.3, 0.72), Vector2(0.335, 0.78), Vector2(0.29, 0.86)]), 16, "water", 1.8)
	f.cloth(3, 5, func(u: float, v: float) -> Vector3: return Vector3(0.1 + u * 0.1, 0.78 - v * 0.5, 0.33 + 0.07 * v), func(_u: float, _v: float) -> String: return "water")
	for x: float in [-0.07, 0.07]:
		f.box(Vector3(x, 1.36, 0.205), Vector3(0.05, 0.02, 0.02), "dark", 1.0, Basis(Vector3.BACK, 0.25 * signf(x)))
	f.lathe(PackedVector2Array([Vector2(0.235, 1.46), Vector2(0.25, 1.5), Vector2(0.15, 1.6), Vector2(0.03, 1.78), Vector2(0.0, 1.78)]), 14, "rust", 1.5)
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(0.26 * s, 1.0, 0.06), Vector3(0.1 * s, 0.84, 0.34), 0.07, 0.055, "canvas", 1.3, 8)


## Two sticks and somebody's good coat, a hat, and a pumpkin that somebody took trouble with.
static func _scare(f: PoiFine) -> void:
	f.pole(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 1.45, 0.0), 0.03, 0.026, "timber", 1.4, 6)
	f.pole(Vector3(-0.56, 1.2, 0.0), Vector3(0.56, 1.24, 0.0), 0.024, 0.024, "timber", 1.4, 6)
	for side: float in [-1.0, 1.0]:
		f.cloth(8, 7, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * lerpf(0.42, 0.62, v), 1.27 - 0.85 * v + 0.03 * sin(u * 19.0) * v, side * lerpf(0.09, 0.17 + 0.03 * sin(u * 12.0), v)),
			func(u: float, v: float) -> String: return "rust" if absf(u - 0.25) < 0.12 and absf(v - 0.55) < 0.12 else "cloth")
		f.pole(Vector3(0.16 * side, 1.22, 0.0), Vector3(0.52 * side, 1.2, 0.0), 0.075, 0.085, "cloth", 1.3, 8)
		for q in 4:
			f.pole(Vector3(0.54 * side, 1.2, 0.0), Vector3(0.7 * side, 1.2 + 0.07 * float(q) - 0.13, 0.03 * float(q % 2)), 0.009, 0.005, "straw", 1.4, 4)
	f.lathe(PackedVector2Array([Vector2(0.0, 1.4), Vector2(0.13, 1.42), Vector2(0.2, 1.54), Vector2(0.18, 1.68), Vector2(0.05, 1.74), Vector2(0.0, 1.72)]), 14, "lamp", 0.85, 0.95)
	for x: float in [-0.075, 0.075]:
		f.box(Vector3(x, 1.6, 0.175), Vector3(0.05, 0.045, 0.04), "ember", 1.3)
	for q in 4:
		f.box(Vector3(-0.08 + 0.053 * float(q), 1.5 + 0.012 * float(q % 2), 0.18), Vector3(0.04, 0.03, 0.04), "ember", 1.3)
	f.lathe(PackedVector2Array([Vector2(0.0, 1.7), Vector2(0.34, 1.69), Vector2(0.33, 1.72), Vector2(0.17, 1.74), Vector2(0.13, 1.95), Vector2(0.05, 2.12), Vector2(0.0, 2.12)]), 14, "dark", 2.2)
