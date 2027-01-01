extends RefCounted
## WaysideThings' second half: the fair, the funeral and the hanging, and the traces of what happened by a road. Same measures, same chisel.

const NAMES := {
	"fair": ["stall", "barrel"], "funeral": ["bier", "grave"], "hanging": ["gallows", "two_wheeler"],
	"trace:battle": ["mound", "warpost"], "trace:settlement_captured": ["beams"], "trace:sacked": ["hearthstone", "beams"], "trace:fire_started": ["burnt"],
	"trace:building_burned": ["burnt"], "trace:famine": ["doorway", "weeds"], "trace:plague": ["marked"], "trace:monster_raid": ["torn", "bones"],
	"trace:caravan_lost": ["wreck", "wheel", "burst"], "trace:flood": ["tidestone"], "trace:burned_camp": ["scatter", "ribs"], "trace:abandoned_field": ["ridge", "weeds"],
}
const LIES := {"mound": Vector2(0.4, 0.9), "bier": Vector2(0.9, 0.3), "scatter": Vector2(0.6, 0.6), "torn": Vector2(0.6, 0.2), "burst": Vector2(0.3, 0.3), "bones": Vector2(0.3, 0.8), "weeds": Vector2(0.4, 0.4),
	"flotsam": Vector2(0.7, 0.4)}
const STANDS := {"stall": Vector2(1.0, 0.5), "gallows": Vector2(1.1, 0.1), "two_wheeler": Vector2(0.8, 0.6), "beams": Vector2(1.2, 0.8), "wreck": Vector2(0.9, 0.6), "grave": Vector2(0.9, 0.4), "doorway": Vector2(0.6, 0.1),
	"burnt": Vector2(0.2, 0.2), "ribs": Vector2(1.0, 0.6)}


## Where the i-th of a cast stands and what he looks at (x along the road, z away from it); [] for a kind that is not ours.
static func spot(kind: String, i: int) -> Array:
	match kind:
		"fair":
			var l: Array[Vector2] = [Vector2(-3.4, 3.35), Vector2(0.0, 3.35), Vector2(1.75, 0.55), Vector2(3.4, 3.35), Vector2(-3.0, 1.15), Vector2(-1.5, -0.4), Vector2(0.45, 1.2), Vector2(3.0, 1.2), Vector2(-0.6, 0.0), Vector2(3.9, -0.2)]
			var to: Array[Vector2] = [Vector2(-3.4, 0), Vector2(0, 0), Vector2(0, 0.2), Vector2(3.4, 0), Vector2(-3.3, 3), Vector2(1.7, 0.4), Vector2(0.2, 3), Vector2(3.2, 3), Vector2(1.7, 0.5), Vector2(1.7, 0.4)]
			return [l[i % 10], to[i % 10]]
		"funeral":
			var l2: Array[Vector2] = [Vector2(-0.6, -1.05), Vector2(-1.75, 0.1), Vector2(0.7, -1.0), Vector2(1.8, 0.2), Vector2(-1.75, 1.6), Vector2(1.9, 1.5)]
			return [l2[i % 6], Vector2(0, 0.6)]
		"hanging":
			var l3: Array[Vector2] = [Vector2(-2.0, 0.6), Vector2(2.0, 0.6), Vector2(-1.1, -1.3), Vector2(1.0, -1.5), Vector2(-0.1, -1.9), Vector2(2.2, -1.1)]
			return [l3[i % 6], l3[i % 6] + Vector2(0, -1) if i < 2 else Vector2(0, 1.2)]
	return []


static func plan(kind: String, put: Callable, some: Callable, key: int) -> void:
	var s := -1.0 if key % 7 < 4 else 1.0
	var road := Vector2(0, -1)
	match kind:
		"fair":
			for q in 3:
				put.call("stall", Vector2(-3.4 + 3.4 * float(q), 2.4), road, 1.0, {"goods": (key + q) % 3, "hue": q})
			put.call("barrel", Vector2(2.35, 0.35), road, 0.3)
			put.call("barrel", Vector2(-1.75, 3.1), road, 0.3)
			put.call("basket", Vector2(1.7, 2.9), road, 0.3, {"r": 0.27, "h": 0.36, "full": true})
		"funeral":
			put.call("bier", Vector2.ZERO, road, 0.0)
			put.call("grave", Vector2(0, 1.75), road, 0.0)
			put.call("spade", Vector2(s * 1.25, 2.55), road, 0.1)
		"hanging":
			put.call("gallows", Vector2(0, 1.2), road, 0.0)
			put.call("two_wheeler", Vector2(0, 1.2), road, 0.0)
		"trace:battle":
			var n := 3 + key % 3
			for q in n:
				put.call("mound", Vector2(-1.3 * float(n - 1) * 0.5 + 1.3 * float(q), 0.4 + 0.12 * float((key >> q) % 3)), road, 0.0, {"l": 1.8})
				if (key >> q) % 2 == 0:
					put.call("cross", Vector2(-1.3 * float(n - 1) * 0.5 + 1.3 * float(q), 1.55), road, 0.0, {"solid": false})
			put.call("warpost", Vector2(s * (0.65 * float(n - 1) + 1.0), 0.0), road, 0.2)
		"trace:settlement_captured", "trace:sacked":
			put.call("beams", Vector2(0, 1.0), Vector2(0.2 * s, -1), 1.3)
			if kind == "trace:sacked":
				put.call("hearthstone", Vector2(-s * 2.2, 1.3), Vector2(s, -0.3), 0.6)
			put.call("weeds", Vector2(s * 2.1, 0.3), road, 0.0)
		"trace:fire_started", "trace:building_burned":
			for q in 5:
				var a := TAU * float(q) / 5.0 + 0.4
				put.call("burnt", Vector2(cos(a) * float(some.call(40 + q, 1.0, 2.6)), sin(a) * 1.6 + 0.9), Vector2(cos(a * 3.0), sin(a * 3.0)), 0.3, {"h": some.call(50 + q, 0.5, 1.9)})
			for q in 3:
				put.call("weeds", Vector2(-1.6 + 1.6 * float(q), 0.3 + 0.8 * float(q % 2)), road, 0.0)
		"trace:famine":
			put.call("doorway", Vector2(0, 0.9), road, 0.3)
			put.call("weeds", Vector2(-1.0, 0.2), road, 0.0, {"h": 0.8})
			put.call("weeds", Vector2(1.1, 0.5), road, 0.0, {"h": 0.9})
			put.call("weeds", Vector2(0.3, 1.9), road, 0.0, {"h": 0.7})
			put.call("torn", Vector2(-s * 2.4, 1.2), Vector2(0.2, 1), 0.0, {"w": 1.4, "h": 0.9, "lean": 0.5})
		"trace:plague":
			put.call("marked", Vector2(-0.75, 0.0), road, 0.2, {"cross": true})
			put.call("marked", Vector2(0.75, 0.0), road, 0.2)
			put.call("weeds", Vector2(1.6, 0.8), road, 0.0)
		"trace:monster_raid":
			for q in 4:
				put.call("torn", Vector2(-2.4 + 1.6 * float(q), 0.6 + 0.25 * float(q % 2)), Vector2(0.15 * float(q - 1), -1), 0.0, {"w": 1.45, "h": 1.0, "lean": [0.15, 1.35, 0.7, 0.2][(q + key) % 4]})
			put.call("bones", Vector2(s * 0.7, -0.9), Vector2(1, 0.4), 0.0, {"solid": false})
		"trace:caravan_lost":
			put.call("wreck", Vector2(0, 0.7), Vector2(0.25, -1), 1.0)
			put.call("wheel", Vector2(s * 1.9, -0.3), Vector2(0.2, 1), 0.0, {"r": 0.46, "gone": 3, "flat": true, "solid": false})
			put.call("burst", Vector2(-s * 1.7, -0.2), Vector2(0.4, 1), 0.3)
			put.call("weeds", Vector2(-s * 0.9, 1.9), road, 0.0)
		"trace:flood":
			for q in 4:
				put.call("tidestone", Vector2(-2.1 + 1.35 * float(q), 0.5 + 0.6 * float((q + key) % 2)), Vector2(cos(float(q)), sin(float(q))), 0.4, {"h": some.call(60 + q, 0.55, 1.15)})
			put.call("flotsam", Vector2(0.1, -0.35), Vector2(0.2, 1), 0.0)
		"trace:burned_camp":
			put.call("scatter", Vector2.ZERO, road, 0.0)
			put.call("ribs", Vector2(-s * 0.35, 2.7), road, 1.0)
			put.call("pack", Vector2(s * 1.6, 1.1), Vector2(-s, 0.2), 0.3, {"small": true})
		"trace:abandoned_field":
			for q in 5:
				put.call("ridge", Vector2(-2.4 + 1.25 * float(q), 1.6), road, 0.0, {"l": 4.2 if q < 3 else 2.0, "row": 0 if q < 3 else 9})
			put.call("weeds", Vector2(1.7, 2.6), road, 0.0, {"h": 0.7})
			put.call("weeds", Vector2(2.9, 1.3), road, 0.0, {"h": 0.6})
			put.call("spade", Vector2(s * 0.6, -0.9), Vector2(1, 0), 0.1)


static func draw_of(what: String) -> Callable:
	match what:
		"stall": return _stall
		"bier": return _bier
		"grave": return _grave
		"gallows": return _gallows
		"two_wheeler": return _two_wheeler
		"mound": return _mound
		"warpost": return _warpost
		"beams": return _beams
		"hearthstone": return _hearthstone
		"burnt": return _burnt
		"doorway": return _doorway
		"weeds": return _weeds
		"marked": return _marked
		"torn": return _torn
		"wreck": return _wreck
		"burst": return _burst
		"tidestone": return _tidestone
		"flotsam": return _flotsam
		"scatter": return _scatter
		"ribs": return _ribs
	return Callable()


static func stops(what: String, more: Dictionary) -> Array:
	match what:
		"stall":
			return [[Vector3(0, 0.45, 0), Vector3(2.1, 0.9, 0.8)]]
		"bier":
			return [[Vector3(0, 0.25, 0), Vector3(1.9, 0.5, 0.6)]]
		"grave":
			return [[Vector3(0, 0.15, 0.85), Vector3(1.9, 0.4, 0.6)]]
		"gallows":
			return [[Vector3(-1.35, 1.4, 0), Vector3(0.2, 2.8, 0.2)], [Vector3(1.35, 1.4, 0), Vector3(0.2, 2.8, 0.2)]]
		"two_wheeler":
			return [[Vector3(0, 0.5, 0), Vector3(1.7, 1.0, 1.1)]]
		"warpost", "marked":
			return [[Vector3(0, 0.7, 0), Vector3(0.18, 1.4, 0.18)]]
		"beams":
			return [[Vector3(0, 0.35, 0), Vector3(2.2, 0.7, 1.1)]]
		"hearthstone":
			return [[Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 0.7)]]
		"burnt":
			return [[Vector3(0, 0.3, 0), Vector3(0.3, 0.6, 0.3)]]
		"doorway":
			return [[Vector3(-0.55, 1.0, 0), Vector3(0.16, 2.0, 0.16)], [Vector3(0.55, 1.0, 0), Vector3(0.16, 2.0, 0.16)]]
		"wreck":
			return [[Vector3(0, 0.4, 0), Vector3(1.9, 0.8, 1.1)]]
		"burst":
			return [[Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.5)]]
		"tidestone":
			var h := float(more.get("h", 0.8))
			return [[Vector3(0, h * 0.4, 0), Vector3(h * 0.75, h * 0.8, h * 0.55)]]
	return []


# ------------------------------------------------------------------ the fair, the funeral, the hanging

## A pedlar's stall: a board on trestles, a striped awning on four poles, and what he sells. Its front to +z.
static func _stall(f: PoiFine, more: Dictionary) -> void:
	for x: float in [-0.78, 0.78]:
		for z: float in [-0.24, 0.24]:
			f.pole(Vector3(x, -0.15, z * 1.35), Vector3(x, 0.80, z * 0.3), 0.024, 0.020, "timber", 1.0, 5)
	for q in 3:
		f.box(Vector3(0, 0.83, -0.25 + 0.25 * float(q)), Vector3(2.0, 0.045, 0.238), "plank", f.rr(0.88, 1.12))
	var hue := "cloth" if int(more.get("hue", 0)) != 1 else "accent"
	for x: float in [-1.02, 1.02]:
		f.pole(Vector3(x, -0.3, 0.50), Vector3(x, 1.98, 0.50), 0.026, 0.022, "timber", 1.05, 6)
		f.pole(Vector3(x, -0.3, -0.62), Vector3(x, 2.30, -0.62), 0.026, 0.022, "timber", 1.05, 6)
	f.cloth(16, 9, func(u: float, v: float) -> Vector3:
		var x := lerpf(-1.10, 1.10, u)
		var t := v * 1.18
		if t > 1.0:                                                # it hangs over the front in tongues
			return Vector3(x, 1.99 - (t - 1.0) * (1.25 + 0.55 * absf(sin(u * PI * 8.0))), 0.60 + 0.02 * sin(u * 21.0))
		return Vector3(x, lerpf(2.33, 1.99, t) - 0.07 * sin(t * PI) - 0.02 * sin(u * PI), lerpf(-0.70, 0.60, t)), func(u: float, _v: float) -> String: return hue if int(u * 8.0) % 2 == 0 else "canvas")
	f.cloth(12, 4, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-1.0, 1.0, u), 0.85 - 0.42 * v, 0.385 + 0.018 * sin(u * 34.0) * v), func(_u: float, _v: float) -> String: return "canvas")
	if f.coarse:
		return
	match int(more.get("goods", 0)):
		0:                                                          # pots
			for q in 9:
				var at := Transform3D(Basis.IDENTITY, Vector3(-0.8 + 0.2 * float(q), 0.853, f.rr(-0.22, 0.16)))
				var r := f.rr(0.055, 0.085)
				f.lathe(PackedVector2Array([Vector2(r * 0.6, 0.0), Vector2(r, r * 0.9), Vector2(r * 0.85, r * 1.8), Vector2(r * 0.55, r * 2.1), Vector2(r * 0.68, r * 2.4), Vector2(r * 0.5, r * 2.3), Vector2(0.0, r * 1.2)]), 10, "roof" if q % 3 else "stone2", f.rr(0.85, 1.1), 1.0, at)
		1:                                                          # bolts of cloth and ribbons
			for q in 7:
				var z := -0.24 + 0.14 * float(q % 3)
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.058, 0.0), Vector2(0.060, 0.5), Vector2(0.0, 0.5)]), 9, ["cloth", "accent", "canvas"][q % 3], f.rr(0.85, 1.15), 1.0,
					Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-0.85 + 0.55 * float(q / 3) + 0.03 * float(q % 3), 0.913 + (0.10 if q == 6 else 0.0), z)))
			for q in 6:
				f.cloth(2, 5, func(u: float, v: float) -> Vector3: return Vector3(-0.85 + 0.3 * float(q) + 0.05 * u, 2.05 - 0.45 * v, -0.60 + 0.03 * sin(v * 9.0 + float(q))), func(_u: float, _v: float) -> String: return ["accent", "cloth"][q % 2])
		_:                                                          # loaves, cheeses, apples in bowls
			for q in 6:
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.01), Vector2(0.085, 0.045), Vector2(0.05, 0.085), Vector2(0.0, 0.095)]), 10, "straw", f.rr(0.75, 0.95), 0.75, Transform3D(Basis(Vector3.UP, f.rr(0, 3)), Vector3(-0.8 + 0.17 * float(q % 3), 0.853, -0.16 + 0.24 * float(q / 3))))
			for q in 2:
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.14, 0.05), Vector2(0.13, 0.10), Vector2(0.0, 0.10)]), 14, "bone", 0.95, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.05 + 0.31 * float(q), 0.853, -0.1)))
			for q in 14:
				var a := TAU * float(q) / 7.0
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.02), Vector2(0.036, 0.05), Vector2(0.0, 0.066)]), 7, "roof" if q % 3 else "crop", 1.1, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.72 + cos(a) * 0.09 * (1.0 if q < 7 else 0.5), 0.857 + (0.05 if q >= 7 else 0.0), sin(a) * 0.09 * (1.0 if q < 7 else 0.5))))


## Two trestles and two poles with boards between, and the dead on them, sewn into cloth. Along x.
static func _bier(f: PoiFine, _more: Dictionary) -> void:
	for x: float in [-0.62, 0.62]:
		for s: float in [-1.0, 1.0]:
			f.pole(Vector3(x - 0.10, -0.08, s * 0.24), Vector3(x + 0.03, 0.40, s * 0.20), 0.022, 0.020, "timber", 1.0, 5)
			f.pole(Vector3(x + 0.10, -0.08, s * 0.24), Vector3(x - 0.03, 0.40, s * 0.20), 0.022, 0.020, "timber", 1.0, 5)
		f.pole(Vector3(x, 0.375, -0.30), Vector3(x, 0.375, 0.30), 0.024, 0.024, "timber", 1.05, 6)
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(-1.25, 0.42, s * 0.24), Vector3(1.25, 0.42, s * 0.24), 0.024, 0.022, "timber", 1.1, 6)
	for q in 7:
		f.box(Vector3(-0.75 + 0.25 * float(q), 0.425, 0), Vector3(0.16, 0.022, 0.48), "plank", f.rr(0.85, 1.1))
	var had := f.t
	f.t = had * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.435, 0))
	f._shroud({})
	f.t = had


## An open grave, long side to the road, the earth it gave heaped behind.
static func _grave(f: PoiFine, _more: Dictionary) -> void:
	f.box(Vector3(0, -0.02, 0.0), Vector3(1.95, 0.07, 0.72), "dark", 0.8)      # its dark, seen from any height a man looks from
	for q in 15:                                                    # torn turf round its rim
		var a := TAU * float(q) / 15.0
		WaysideThings._lump(f, Vector3(cos(a) * 1.06, 0.0, sin(a) * 0.46), Vector3(f.rr(0.15, 0.24), f.rr(0.07, 0.13), f.rr(0.09, 0.14)), "soil" if q % 3 else "moss", f.rr(0.8, 1.05), 7)
	WaysideThings._lump(f, Vector3(-0.1, 0.0, 0.92), Vector3(1.0, 0.46, 0.40), "soil", 0.95, 16, 0.3)
	WaysideThings._lump(f, Vector3(0.55, 0.0, 0.98), Vector3(0.6, 0.33, 0.36), "soil", 0.88, 12, 0.3)


static func _gallows(f: PoiFine, _more: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		f.box(Vector3(s * 1.35, 1.35, 0), Vector3(0.15, 3.3, 0.15), "timber", 1.0, Basis(Vector3.BACK, s * 0.02))
		f.box(Vector3(s * 1.02, 2.62, 0), Vector3(0.09, 0.95, 0.09), "timber", 0.92, Basis(Vector3.BACK, -s * 0.78))
		for q in 5:
			var a := TAU * float(q) / 5.0
			WaysideThings._lump(f, Vector3(s * 1.35 + cos(a) * 0.17, 0.0, sin(a) * 0.17), Vector3(0.11, 0.10, 0.10), "rubble", f.rr(0.8, 1.05), 6)
	f.box(Vector3(0, 3.02, 0), Vector3(3.15, 0.16, 0.16), "timber", 1.08)
	for q in 4:
		f.lathe(PackedVector2Array([Vector2(0.092, -0.014), Vector2(0.116, -0.012), Vector2(0.116, 0.012), Vector2(0.092, 0.014)]), 10, "rope", f.rr(0.85, 1.1), 1.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.05 + 0.03 * float(q), 3.02, 0)))
	f.pole(Vector3(0, 2.93, 0), Vector3(0, 2.40, 0), 0.013, 0.013, "rope", 1.0, 6)
	for q in 5:
		f.lathe(PackedVector2Array([Vector2(0.012, -0.012), Vector2(0.027, 0.0), Vector2(0.012, 0.012)]), 8, "rope", 0.95, 1.0, Transform3D(Basis.IDENTITY, Vector3(0, 2.40 + 0.024 * float(q), 0)))
	var was := Vector3(0, 2.39, 0)
	for q in 12:
		var a := TAU * float(q + 1) / 12.0
		var at := Vector3(sin(a) * 0.115, 2.39 - 0.16 * (1.0 - cos(a)), 0)
		f.pole(was, at, 0.012, 0.012, "rope", 1.0, 5)
		was = at


## A two-wheeled cart, its bed along x, its shafts on the ground.
static func _two_wheeler(f: PoiFine, more: Dictionary) -> void:
	_bed(f, 0.72)
	for s: float in [-1.0, 1.0]:
		var had := f.t
		f.t = had * Transform3D(Basis.IDENTITY, Vector3(0.05, 0.50, s * 0.60))
		f._wheel({"r": 0.50, "wood": "timber"}.merged(more))
		f.t = had
		f.pole(Vector3(0.75, 0.66, s * 0.33), Vector3(2.15, 0.05, s * 0.28), 0.032, 0.024, "timber", 1.0, 6)
	f.pole(Vector3(0.05, 0.50, -0.62), Vector3(0.05, 0.50, 0.62), 0.035, 0.035, "timber", 0.9, 6)


static func _bed(f: PoiFine, y: float) -> void:
	for q in 5:
		f.box(Vector3(0, y, -0.38 + 0.19 * float(q)), Vector3(1.62, 0.035, 0.182), "plank", f.rr(0.85, 1.12))
	for s: float in [-1.0, 1.0]:
		f.box(Vector3(0, y - 0.05, s * 0.36), Vector3(1.7, 0.075, 0.07), "timber", 0.95)
		for v in 2:
			f.box(Vector3(0, y + 0.13 + 0.15 * float(v), s * 0.485), Vector3(1.6, 0.12, 0.026), "plank", f.rr(0.88, 1.1))
		for q in 4:
			f.box(Vector3(-0.72 + 0.48 * float(q), y + 0.17, s * 0.507), Vector3(0.05, 0.42, 0.04), "timber", 1.05)
	for v in 2:
		f.box(Vector3(-0.80, y + 0.13 + 0.15 * float(v), 0), Vector3(0.026, 0.12, 0.95), "plank", f.rr(0.88, 1.1))


# ------------------------------------------------------------------ traces

## A grave some years old: grass has grown over it, stones at its edge. Along z.
static func _mound(f: PoiFine, more: Dictionary) -> void:
	var l := float(more.get("l", 1.8)) * 0.5
	var k := f.key
	f.skin(3 if f.coarse else 7, 9 if f.coarse else 20, "moss", func(v: float, a: float) -> Vector3:
		var u := lerpf(-0.3, PI * 0.5, v)
		var n := 1.0 + 0.12 * (VoxelVolume.value_noise(cos(a) * 3.0 + 9.0, sin(a) * 3.0 + v * 2.0, k) * 2.0 - 1.0)
		return Vector3(cos(a) * cos(u) * 0.46 * n, sin(u) * 0.27 * n, sin(a) * cos(u) * l * n), func(v: float, a: float) -> float: return lerpf(0.75, 1.05, v) * (0.88 + 0.24 * f.c.h(int(a * 5.0), int(v * 6.0), 7)))
	for q in (5 if f.coarse else 11):
		var a := TAU * float(q) / (5.0 if f.coarse else 11.0) + f.rr(-0.1, 0.1)
		WaysideThings._lump(f, Vector3(cos(a) * 0.47, 0.0, sin(a) * l), Vector3(f.rr(0.07, 0.13), f.rr(0.05, 0.10), f.rr(0.07, 0.12)), "rubble", f.rr(0.8, 1.1), 6)
	if not f.coarse:
		_tufts(f, 9, 0.40, l * 0.85, 0.13, 0.12)


## Blades of grass over a patch: `half` x and z, on a hump `up` high in its middle.
static func _tufts(f: PoiFine, n: int, hx: float, hz: float, high: float, up: float, role := "leaf") -> void:
	var uv := f._uv(role)
	for q in n:
		var at := Vector3(f.rr(-hx, hx), 0, f.rr(-hz, hz))
		at.y = up * maxf(1.0 - pow(at.x / hx, 2.0) * 0.8 - pow(at.z / hz, 2.0) * 0.4, 0.0) - 0.01
		for s in 5:
			var b := TAU * float(s) / 5.0 + f.rr(-0.4, 0.4)
			var h := high * f.rr(0.7, 1.4)
			var tip := at + Vector3(cos(b) * h * 0.5, h, sin(b) * h * 0.5)
			var side := Vector3(-sin(b), 0, cos(b)) * minf(0.011 + high * 0.03, 0.03)
			for face: float in [-1.0, 1.0]:
				f.tri(at - side, tip, at + side, at + Vector3(cos(b), 0.2, sin(b)) * 0.05 * face, f.shade(role, at, 0.65), f.shade(role, tip, 1.2), f.shade(role, at, 0.65), uv)


## A post with a split shield nailed to it, its face to the road (+z).
static func _warpost(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0, -0.4, 0), Vector3(0.03, 1.55, 0.0), 0.062, 0.050, "deadwood", 1.0, 8)
	var had := f.t
	f.t = had * Transform3D(Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.02, 1.12, 0.062))
	f._round_shield({"r": 0.38, "cut": true})
	f.t = had
	_tufts(f, 5, 0.22, 0.22, 0.2, 0.0)


## What is left of a house: posts burnt to points, a tie beam fallen across, rafters under it, ash.
static func _beams(f: PoiFine, _more: Dictionary) -> void:
	for q in 4:
		var x := -1.3 if q % 2 == 0 else 1.3
		var z := -0.6 if q < 2 else 0.75
		var h := f.rr(0.45, 1.85)
		f.pole(Vector3(x, -0.3, z), Vector3(x + f.rr(-0.08, 0.08), h, z + f.rr(-0.08, 0.08)), 0.095, 0.035, "char", f.rr(0.85, 1.2), 7)
	f.pole(Vector3(-1.55, 0.10, 0.45), Vector3(1.25, 0.92, -0.30), 0.092, 0.065, "char", 1.05, 7)
	for q in 7:
		var x := lerpf(-1.1, 1.1, float(q) / 6.0) + f.rr(-0.1, 0.1)
		f.pole(Vector3(x, 0.03, f.rr(-0.7, -0.2)), Vector3(x + f.rr(-0.5, 0.5), f.rr(0.18, 0.6), f.rr(0.3, 0.95)), f.rr(0.035, 0.055), f.rr(0.015, 0.03), "char" if q % 3 else "timber", f.rr(0.8, 1.25), 6)
	WaysideThings._lump(f, Vector3(0.1, -0.02, 0.1), Vector3(1.35, 0.13, 0.80), "ash", 0.8, 16, 0.35)
	WaysideThings._lump(f, Vector3(-0.6, 0.0, 0.3), Vector3(0.45, 0.22, 0.35), "char", 1.0, 10, 0.3)
	if not f.coarse:
		_tufts(f, 7, 1.3, 0.8, 0.2, 0.05)


## A hearth with its back wall standing, soot up it; open to +z.
static func _hearthstone(f: PoiFine, _more: Dictionary) -> void:
	f.box(Vector3(0, 0.04, 0.15), Vector3(1.15, 0.14, 0.85), "stone", 0.95)
	for v in 6:
		var n := 4 if v % 2 == 0 else 3
		for q in n:
			if v >= 4 and q == (v + 1) % n:
				continue
			var w := 1.04 / float(n)
			f.box(Vector3(-0.52 + w * (float(q) + 0.5), 0.21 + 0.19 * float(v), -0.16), Vector3(w - 0.018, 0.175, f.rr(0.24, 0.29)), "stone", (0.45 if absf(-0.52 + w * (float(q) + 0.5)) < 0.3 and v < 4 else 0.95) * f.rr(0.88, 1.1), Basis(Vector3.UP, f.rr(-0.04, 0.04)))
	for s: float in [-1.0, 1.0]:
		for v in 3:
			f.box(Vector3(s * 0.47, 0.20 + 0.18 * float(v), 0.16), Vector3(0.20, 0.17, 0.36), "stone", f.rr(0.78, 1.0), Basis(Vector3.UP, f.rr(-0.06, 0.06)))
	WaysideThings._lump(f, Vector3(0, 0.10, 0.18), Vector3(0.26, 0.07, 0.2), "ash", 0.8, 9)


## A tree's stump burnt hollow, green coming at its foot.
static func _burnt(f: PoiFine, more: Dictionary) -> void:
	var h := float(more.get("h", 1.0))
	var k := f.key
	f.skin(4 if f.coarse else 7, 7 if f.coarse else 11, "char", func(v: float, a: float) -> Vector3:
		var jag := (0.72 + 0.5 * f.c.h(k, int(a / TAU * 11.0 + 0.01), 3)) if v > 0.7 else 1.0
		var r := lerpf(0.24, 0.10, pow(v, 0.6)) * (0.35 if v > 0.95 else 1.0)
		return Vector3(cos(a) * r + 0.10 * v, lerpf(-0.12, h, v) * (jag if v <= 0.95 else 0.7), sin(a) * r), func(v: float, a: float) -> float: return 0.75 + 0.6 * f.c.h(int(a * 4.0), int(v * 4.0), 13))
	for q in 4:
		var a := TAU * float(q) / 4.0 + f.rr(-0.3, 0.3)
		f.pole(Vector3(cos(a) * 0.14, 0.08, sin(a) * 0.14), Vector3(cos(a) * 0.45, -0.05, sin(a) * 0.45), 0.055, 0.02, "char", 1.0, 5)
	if not f.coarse:
		_tufts(f, 6, 0.42, 0.42, 0.2, 0.0)


## A doorway left standing, its door hung open by one hinge, wattle beside it. Seen from +z.
static func _doorway(f: PoiFine, _more: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		f.box(Vector3(s * 0.55, 0.92, 0), Vector3(0.13, 2.25, 0.13), "timber", f.rr(0.85, 1.05), Basis(Vector3.BACK, 0.035))
	f.box(Vector3(-0.03, 2.03, 0), Vector3(1.42, 0.14, 0.15), "timber", 1.0, Basis(Vector3.BACK, 0.05))
	var leaf := Transform3D(Basis(Vector3.UP, 1.05) * Basis(Vector3.BACK, -0.09), Vector3(-0.46, 0.0, 0.06))
	var had := f.t
	f.t = had * leaf
	for q in 5:
		f.box(Vector3(0.10 + 0.175 * float(q), 0.98, 0), Vector3(0.168, 1.74 - (0.35 if q == 3 else 0.0), 0.032), "door" if f.c.roles.has("door") else "plank", f.rr(0.8, 1.05))
	for y: float in [0.45, 1.5]:
		f.box(Vector3(0.45, y, 0.03), Vector3(0.86, 0.10, 0.03), "timber", 0.95)
	f.t = had
	for s: float in [-1.0, 1.0]:                                    # what is left of the wall
		var l := 0.8 if s < 0.0 else 0.45
		f.t = had * Transform3D(Basis.IDENTITY, Vector3(s * (0.62 + l * 0.5), 0, 0))
		f._hurdle({"w": l, "h": 1.15 if s < 0.0 else 0.7, "drop": 0.3})
	f.t = had
	f.box(Vector3(0, 0.02, 0), Vector3(1.0, 0.10, 0.24), "stone", 0.95)


## Nettles and long grass where nobody walks any more.
static func _weeds(f: PoiFine, more: Dictionary) -> void:
	var h := float(more.get("h", 0.55))
	if f.coarse:
		_tufts(f, 4, 0.5, 0.45, h, 0.0)
		return
	_tufts(f, 14, 0.62, 0.55, h * 0.6, 0.0)
	var uv := f._uv("leaf")
	for q in 9:                                                     # stems with leaves in pairs
		var at := Vector3(f.rr(-0.5, 0.5), -0.03, f.rr(-0.42, 0.42))
		var top := at + Vector3(f.rr(-0.08, 0.08), h * f.rr(0.8, 1.25), f.rr(-0.08, 0.08))
		f.pole(at, top, 0.008, 0.004, "leaf", 0.8, 4)
		for v in 5:
			var p := at.lerp(top, 0.25 + 0.17 * float(v))
			for s in 2:
				var a := float(v) * 1.57 + PI * float(s)
				var l := 0.115 * (1.15 - 0.15 * float(v))
				var tip := p + Vector3(cos(a) * l, -0.02, sin(a) * l)
				var side := Vector3(-sin(a), 0, cos(a)) * l * 0.32
				var mid := p.lerp(tip, 0.4) + Vector3(0, 0.02, 0)
				for face: float in [-1.0, 1.0]:
					var core := mid + Vector3(0, 0.05 * face, 0)
					f.tri(p, mid - side, mid + side, core, f.shade("leaf", p, 0.75), f.shade("leaf", mid, 1.05), f.shade("leaf", mid, 1.05), uv)
					f.tri(mid - side, tip, mid + side, core, f.shade("leaf", mid, 1.05), f.shade("leaf", tip, 1.2), f.shade("leaf", mid, 1.05), uv)


## A gatepost; `cross`: one is cut in it and limed, and lime lies at its foot. To the road, +z.
static func _marked(f: PoiFine, more: Dictionary) -> void:
	f.box(Vector3(0, 0.55, 0), Vector3(0.20, 1.75, 0.20), "timber", 0.95, Basis(Vector3.BACK, 0.03), 0.92)
	f.box(Vector3(-0.03, 1.45, 0), Vector3(0.24, 0.07, 0.24), "timber", 1.1, Basis(Vector3.BACK, 0.03), 0.6)
	if bool(more.get("cross", false)):
		f.box(Vector3(-0.012, 1.00, 0.098), Vector3(0.042, 0.42, 0.012), "bone", 1.15)
		f.box(Vector3(-0.012, 1.08, 0.099), Vector3(0.15, 0.042, 0.012), "bone", 1.15)
		WaysideThings._lump(f, Vector3(0.45, -0.02, 0.18), Vector3(0.55, 0.045, 0.30), "bone", 1.05, 13, 0.4)
	else:
		for y: float in [0.45, 0.85]:                              # the gate's own rails, broken off
			f.pole(Vector3(0.08, y, 0), Vector3(f.rr(0.4, 0.75), y - 0.12, 0.08), 0.034, 0.022, "timber", 1.0, 5)


## A hurdle as something threw it, `lean` from upright.
static func _torn(f: PoiFine, more: Dictionary) -> void:
	var had := f.t
	var lean := float(more.get("lean", 0.6))
	f.t = had * Transform3D(Basis(Vector3.BACK, 0.12 * sin(lean * 9.0)) * Basis(Vector3.RIGHT, -lean), Vector3(0, 0.05, 0))
	f._hurdle({"w": more.get("w", 1.4), "h": more.get("h", 1.0), "drop": 0.25 if lean > 0.5 else 0.0})
	f.t = had
	if not f.coarse:
		for q in 5:
			f.pole(Vector3(f.rr(-0.6, 0.6), 0.02, f.rr(0.2, 0.6)), Vector3(f.rr(-0.6, 0.6), 0.04, f.rr(0.2, 0.6)), 0.013, 0.007, "bark", 1.0, 4)


## A wagon on its side by the ditch, a wheel still on it.
static func _wreck(f: PoiFine, _more: Dictionary) -> void:
	var had := f.t
	f.t = had * Transform3D(Basis(Vector3.RIGHT, 0.62) * Basis(Vector3.BACK, 0.08), Vector3(0, 0.0, 0.10))
	_bed(f, 0.42)
	f.pole(Vector3(0.05, 0.30, -0.68), Vector3(0.05, 0.30, 0.60), 0.035, 0.035, "timber", 0.9, 6)
	f.pole(Vector3(0.75, 0.36, 0.30), Vector3(1.75, 0.10, 0.36), 0.032, 0.012, "timber", 1.0, 6)
	f.t = had * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0.05, 0.62, -0.42))
	f._wheel({"r": 0.46, "gone": 1})
	f.t = had
	if not f.coarse:
		_tufts(f, 9, 0.9, 0.7, 0.26, 0.0)


## A crate that burst: boards apart, straw out of it.
static func _burst(f: PoiFine, _more: Dictionary) -> void:
	for q in 3:
		f.box(Vector3(0.0, 0.07 + 0.145 * float(q), -0.24), Vector3(0.62, 0.13, 0.024), "plank", f.rr(0.85, 1.1), Basis(Vector3.BACK, 0.05 * float(q)))
		f.box(Vector3(-0.30, 0.07 + 0.145 * float(q), 0.0), Vector3(0.024, 0.13, 0.48), "plank", f.rr(0.85, 1.1))
	for q in 4:
		f.box(Vector3(f.rr(0.1, 0.6), 0.03, f.rr(0.1, 0.55)), Vector3(0.58, 0.022, 0.12), "plank", f.rr(0.85, 1.15), Basis(Vector3.UP, f.rr(-1.2, 1.2)) * Basis(Vector3.RIGHT, f.rr(-0.15, 0.15)))
	WaysideThings._lump(f, Vector3(0.0, 0.0, 0.05), Vector3(0.32, 0.16, 0.26), "straw", 0.9, 10, 0.4)
	if not f.coarse:
		_tufts(f, 8, 0.45, 0.4, 0.09, 0.1, "straw")


## A boulder, silt dried grey on it to one height all round.
static func _tidestone(f: PoiFine, more: Dictionary) -> void:
	var h := float(more.get("h", 0.8))
	var k := f.key
	f.skin(5 if f.coarse else 12, 8 if f.coarse else 15, "rubble", func(v: float, a: float) -> Vector3:
		var u := lerpf(-0.35, PI * 0.5, v)
		var n := 1.0 + 0.2 * (VoxelVolume.value_noise(cos(a) * 2.0 + 9.0, sin(a) * 2.0 + v * 2.6, k) * 2.0 - 1.0)
		return Vector3(cos(a) * cos(u) * h * 0.52 * n, sin(u) * h * n, sin(a) * cos(u) * h * 0.38 * n), func(v: float, a: float) -> float:
		var y := sin(lerpf(-0.35, PI * 0.5, v)) * h
		return (0.55 if absf(y - 0.46) < 0.05 else (1.28 if y < 0.42 else 0.9)) * (0.92 + 0.16 * f.c.h(k, int(a * 3.0), int(v * 6.0))))


static func _flotsam(f: PoiFine, _more: Dictionary) -> void:
	for q in (4 if f.coarse else 13):
		var x := lerpf(-1.4, 1.4, float(q) / 12.0)
		f.pole(Vector3(x - f.rr(0.2, 0.5), 0.02, f.rr(-0.25, 0.25)), Vector3(x + f.rr(0.2, 0.5), f.rr(0.02, 0.14), f.rr(-0.25, 0.25)), f.rr(0.014, 0.045), f.rr(0.006, 0.02), "deadwood", f.rr(0.8, 1.2), 5)
	WaysideThings._lump(f, Vector3(0.2, -0.02, 0.0), Vector3(1.4, 0.07, 0.32), "soil", 0.9, 14, 0.4)


## A fire ring somebody kicked apart.
static func _scatter(f: PoiFine, _more: Dictionary) -> void:
	for q in 11:
		var a := TAU * float(q) / 11.0 + f.rr(-0.3, 0.3)
		var d := 0.55 if q % 3 == 0 else f.rr(0.7, 1.35)
		var r := f.rr(0.10, 0.16)
		WaysideThings._lump(f, Vector3(cos(a) * d, 0.0, sin(a) * d), Vector3(r, r * 0.85, r * 0.9), "rubble", f.rr(0.6, 1.0), 7)
	WaysideThings._lump(f, Vector3(0.1, -0.01, 0.0), Vector3(0.75, 0.05, 0.6), "ash", 0.75, 14, 0.4)
	for q in 6:
		var a := f.rr(0, TAU)
		var p := Vector3(cos(a), 0, sin(a)) * f.rr(0.1, 0.8) + Vector3(0, 0.04, 0)
		f.pole(p, p + Vector3(cos(a + 1.9) * 0.45, f.rr(-0.01, 0.06), sin(a + 1.9) * 0.45), 0.036, 0.020, "char", f.rr(0.85, 1.2), 6)


## The poles of a shelter whose sheet has burnt: rags of it left.
static func _ribs(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(-1.1, -0.3, 0.6), Vector3(-1.06, 1.5, 0.6), 0.045, 0.034, "char", 1.1, 7)
	f.pole(Vector3(1.1, -0.3, 0.6), Vector3(1.0, 0.85, 0.65), 0.045, 0.028, "char", 1.0, 7)
	f.pole(Vector3(-1.2, 1.52, 0.6), Vector3(1.05, 0.10, 0.1), 0.036, 0.022, "char", 1.05, 7)
	for q in 3:
		var x := -0.85 + 0.6 * float(q)
		f.pole(Vector3(x, 1.42 - 0.38 * float(q), 0.52 - 0.13 * float(q)), Vector3(x - 0.05, -0.2, -0.85), 0.026, 0.018, "char", f.rr(0.9, 1.2), 5)
	f.cloth(7, 6, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-1.0, -0.2, u), lerpf(1.42, 0.35, v) - 0.33 * u * (1.0 - v) + 0.03 * sin(u * 15.0), lerpf(0.55, -0.55, v) + 0.03 * sin(v * 11.0)),
		func(u: float, v: float) -> String: return "char" if v > 0.6 or u > 0.7 else "canvas", func(u: float, v: float) -> bool: return f.c.h(int(u * 7.0), int(v * 6.0), 41) > 0.25 + 0.4 * v)
