class_name FinePieces
extends RefCounted
## The furniture of every house of every people, drawn in the grain of the Flagon's hall. A builder sets a piece down as it always did, in
## voxels: that stays its body. What one sees is drawn here, in the same box: this KIND of thing, as this people makes it, as far as its
## owner's means go, and by the house's own seed, so that no two houses have the same one.
## The peoples' manners are data (interiors/piece_manners.json). No place and no person is ever asked for.
##
## draw(k, kind, box, style): `box` {o: the back corner on the floor, u: along the piece, d: out of its wall, w, deep, high}, in voxels of
## the prefab; `style` of(people, wealth, seed). has(kind): whether it is drawn here; what is not stays as its voxels.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const Upper := preload("res://world/grammar/flagon_upper.gd")
const FlagonLook := preload("res://world/grammar/flagon_look.gd")
const _Theme := preload("res://themes/theme_data.gd")
const TABLE := "interiors/piece_manners.json"
const U := Vector3.UP

## The builders' names for one and the same thing.
const SAME := {"chest": "chest", "strongbox": "chest", "bed": "bed", "pallet_bed": "bed", "berth": "bed", "bunk": "bunk", "bunk_bed": "bunk", "bedroll": "bedroll", "barrel": "barrel", "keg": "barrel",
	"barrels": "barrels", "casks": "barrels", "interior_hearth": "hearth", "counter": "counter", "bar": "counter", "crate": "crate", "crates": "crates", "candle": "candle", "candles": "candle",
	"block": "seat", "stool": "seat"}
const ROLES := {
	"weather": ["#6b5138", "#775b40", "#5f4731", "#80664a"],  # theme-lint: ok (house stuff)
	"bog": ["#3b2c20", "#463526", "#33261c"],  # theme-lint: ok (house stuff)
	"willow": ["#8a7148", "#977d52", "#7c653f"],  # theme-lint: ok (house stuff)
	"reed": ["#9c8750", "#a9935a", "#8b7745"],  # theme-lint: ok (house stuff)
	"pine": ["#a37a4a", "#b08654", "#946d40"],  # theme-lint: ok (house stuff)
	"cedar": ["#7e4a30", "#8b5538", "#714129"],  # theme-lint: ok (house stuff)
	"clay": ["#a4714c", "#94643f", "#b07d57"],  # theme-lint: ok (house stuff)
	"lime": ["#c6b797", "#b9a988"],  # theme-lint: ok (house stuff)
	"paint": ["#a5502c", "#96472a"],  # theme-lint: ok (house stuff)
	"paint2": ["#2f6a62", "#2a5f58"],  # theme-lint: ok (house stuff)
	"char": ["#1d1712", "#2a211a"],  # theme-lint: ok (house stuff)
	"husk": ["#a8934f", "#b5a05c", "#968244"],  # theme-lint: ok (house stuff)
}
const KINDS := {"lime": 2.0, "clay": 2.0, "paint": 3.0, "paint2": 3.0, "char": 2.0, "husk": 7.0}      # theme-lint: ok (a stuff to draw in)

var k: FineCraft
var h := Upper.new()
var s: Dictionary              # the style
var o: Vector3
var u: Vector3
var d: Vector3
var w: float
var deep: float
var high: float


static func has(kind: String) -> bool:
	return SAME.has(kind)


## What can be drawn, told apart (a berth is a bed).
static func thing(kind: String) -> String:
	return String(SAME.get(kind, ""))


## A craft that knows every stuff the pieces are made of.
static func craft() -> FineCraft:
	var c := FineCraft.new()
	c.set_roles(FlagonLook.ROLES, FlagonLook.KINDS)
	c.add_roles(Upper.ROLES, Upper.KINDS)
	c.add_roles(ROLES, KINDS)
	c.uneven = 0.045
	return c


## How `people` makes things, as far as `wealth` (0 to 3) goes; `seed` is the house's: which of its forms, and how worn.
static func of(people: String, wealth: int, seed: int) -> Dictionary:
	var t := _Theme.table(TABLE)
	var m: Dictionary = t.get(people, t.get("default", {}))
	var step := 0 if wealth <= 0 else (1 if wealth < 3 else 2)
	var out := {"step": step, "seed": seed, "motif": String(m.get("motif", "none")) if step > 0 else "none", "dark": String(m["dark"])}
	for key: String in ["wood", "metal", "cloth", "cloth2"]:
		out[key] = String((m[key] as Array)[step])
	for key2: String in ["chest", "bed", "barrel", "hearth", "counter", "crate", "candle", "seat"]:
		var forms: Array = m[key2]
		out[key2] = String(forms[posmod(hash([seed, key2]), forms.size())])
	return out


static func draw(c: FineCraft, kind: String, box: Dictionary, style: Dictionary) -> void:
	var me := new()
	me.k = c
	me.h.k = c
	me.s = style
	me.o = box["o"]
	me.u = box["u"]
	me.d = box["d"]
	me.w = box["w"]
	me.deep = box["deep"]
	me.high = box["high"]
	c._k = posmod(hash([style["seed"], kind, roundi(me.o.x), roundi(me.o.y), roundi(me.o.z)]), 1 << 20)
	me.call("_" + thing(kind))


func _p(i: float, j: float, y: float) -> Vector3:
	return o + u * i + d * j + U * y


func _metal() -> String:
	return String(s["metal"]) if String(s["metal"]) != "" else "cord"


func _half(i: float, y: float, j: float) -> Vector3:
	return Vector3(absf(u.x) * i + absf(d.x) * j, y, absf(u.z) * i + absf(d.z) * j)


# ------------------------------------------------------------------ what is on good pieces

## The people's mark, cut or painted along a strip: middle `c`, along `a` for `long`, `tall` high, on a face that looks to `n`.
func _motif(c: Vector3, a: Vector3, up: Vector3, n: Vector3, long: float, tall: float, role: String) -> void:
	var what := String(s["motif"])
	if what == "none" or long < 3.0:
		return
	var n_of := maxi(2, roundi(long / (tall * 1.7)))
	var step := long / float(n_of)
	var q := c - a * long * 0.5 + n * 0.1
	for i in n_of:
		var m := q + a * step * (float(i) + 0.5)
		match what:
			"notch":
				k.bar(role, m - up * tall * 0.4 - a * step * 0.2, m + up * tall * 0.4 + a * step * 0.2, n, 0.22, 0.1)
			"diamond":
				var e: Array[Vector3] = [m - a * step * 0.4, m + up * tall * 0.45, m + a * step * 0.4, m - up * tall * 0.45, m - a * step * 0.4]
				k.rod(role, e, 0.17, 4)
			"wave":
				var v: Array[Vector3] = []
				for t in 6:
					var f := float(t) / 5.0
					v.append(m + a * step * (f - 0.5) + up * tall * 0.32 * sin(f * TAU))
				k.rod(role, v, 0.17, 4)
			"knot":                                                  # two cords that cross and cross again
				for side: float in [-1.0, 1.0]:
					var l: Array[Vector3] = []
					for t2 in 7:
						var f2 := float(t2) / 6.0
						l.append(m + a * step * (f2 - 0.5) + up * side * tall * 0.34 * cos(f2 * TAU) + n * 0.12 * side * sin(f2 * TAU))
					k.rod(role, l, 0.19, 4)
			"sun":
				k.hoop(role, m, n, tall * 0.24, 0.15, 9)
				for r in 8:
					var an := TAU * float(r) / 8.0
					var way := a * cos(an) + up * sin(an)
					k.rod(role, [m + way * tall * 0.3, m + way * tall * 0.46], 0.12, 3)
			"leaf":
				for side2: float in [-1.0, 1.0]:
					k.bar(role, m + up * side2 * tall * 0.06, m + a * step * 0.34 + up * side2 * tall * 0.38, n, 0.42, 0.09)
				k.rod(role, [m - a * step * 0.5, m + a * step * 0.5], 0.13, 4)
			"stud":
				k.turned(role, m, n, [Vector2(0.42, 0.0), Vector2(0.3, 0.26), Vector2(0.0, 0.36)], 7)


## Withies or reeds woven round a box that stands at `c`: half sizes `hi`, `hj`; it bellies a little in the middle. Every strand goes over
## one stake and under the next, so each little field bulges or sinks against its neighbours.
func _weave(role: String, c: Vector3, hi: float, hj: float, tall: float, round := false) -> void:
	var rows := maxi(3, roundi(tall / 0.72))
	var n_of := 2 * maxi(8, roundi((hi + hj) * 1.15))
	var e := 1.0 if round else 0.42
	var ways: Array[Vector3] = []
	for i in n_of + 1:
		var an := TAU * (float(i) + 0.5) / float(n_of)
		ways.append(u * signf(cos(an)) * pow(absf(cos(an)), e) * hi + d * signf(sin(an)) * pow(absf(sin(an)), e) * hj)
	var step := tall / float(rows)
	for r in rows:
		var y := step * float(r)
		var belly := 1.0 - 0.10 * pow(absf((y + step * 0.5) / tall * 2.0 - 1.1), 2.0)
		var tone := k.between(0.88, 1.08)
		var t := k.rnd()
		for i2 in n_of:
			var q0 := ways[i2] * belly
			var q1 := ways[i2 + 1] * belly
			var n := ((q0 + q1) * 0.5).normalized()
			var over := (i2 + r) % 2 == 0
			var out := n * (0.34 if over else 0.05)
			var m0 := c + q0 + out + U * (y + step * 0.5)
			var m1 := c + q1 + out + U * (y + step * 0.5)
			var g := tone * (1.06 if over else 0.78)
			k.plain(role, c + q0 + U * y, c + q1 + U * y, m1, m0, (n - U * 0.5).normalized(), t, g * 0.88)
			k.plain(role, m0, m1, c + q1 + U * (y + step), c + q0 + U * (y + step), (n + U * 0.5).normalized(), t, g)


# ------------------------------------------------------------------ the pieces

func _chest() -> void:
	var c := _p(w * 0.5, deep * 0.5, 0.0)
	var hu := w * 0.5 - 0.5
	var hn := deep * 0.5 - 0.6
	var wood := String(s["wood"])
	var metal := _metal()
	match String(s["chest"]):
		"plank":
			h._chest(c, u, d, hu, hn, high - 0.6, wood, metal)
			_motif(c + d * (hn + 0.1) + U * high * 0.42, u, U, d, hu * 0.9, high * 0.3, String(s["dark"]))
		"ark":                                                     # boards let into four posts that are its feet; the lid a shallow roof
			for a: float in [-1.0, 1.0]:
				for b: float in [-1.0, 1.0]:
					k.bar(wood, c + u * a * (hu - 0.3) + d * b * (hn - 0.2), c + u * a * (hu - 0.3) + d * b * (hn - 0.2) + U * (high - 2.0), u, 0.85, 0.75, {"segs": 2})
				k.bar(wood, c + u * a * (hu - 0.5) + U * (high * 0.48) - d * (hn - 0.6), c + u * a * (hu - 0.5) + U * (high * 0.48) + d * (hn - 0.6), u, high * 0.5 - 2.4, 0.35, {"strips": 3})
				for t in 2:
					var tilt := (U + d * a * 0.4).normalized()
					var at := c + d * a * hn * (0.27 + 0.5 * float(t)) + U * (high - 0.6 - 0.75 * float(t))
					k.bar(wood, at - u * (hu + 0.5), at + u * (hu + 0.5), tilt, hn * 0.29, 0.42, {"strips": 3})
				k.bar(wood, c + d * a * (hn - 0.5) + U * (high * 0.48) - u * (hu - 1.0), c + d * a * (hn - 0.5) + U * (high * 0.48) + u * (hu - 1.0), d, high * 0.5 - 2.4, 0.35, {"strips": 4, "segs": 2})
			for e: float in [-1.0, 1.0]:
				k.hoop(metal, c - d * hn + u * e * hu * 0.6 + U * (high - 1.8), u, 0.5, 0.16, 7)
			_motif(c + d * (hn - 0.1) + U * high * 0.5, u, U, d, hu * 1.3, high * 0.34, metal if int(s["step"]) == 2 else String(s["dark"]))
		"woven":
			_weave(wood, c, hu, hn, high - 2.2)
			h._lump("char", c + U * (high - 3.0), _half(hu - 0.8, 0.5, hn - 0.8), 0.3, 0.0, 1.0, 3, 12)
			_weave(wood, c + U * (high - 2.3), hu + 0.35, hn + 0.35, 1.7)
			h._lump(wood, c + U * (high - 1.0), _half(hu + 0.1, 1.0, hn + 0.1), 0.35, 0.0, 0.9, 4, 16)
			for x: float in [-0.5, 0.5]:
				k.rod("cord", [c + u * hu * x + d * (hn + 0.6) + U * 1.0, c + u * hu * x + d * (hn + 0.7) + U * (high - 0.6), c + u * hu * x + U * (high + 0.1), c + u * hu * x - d * (hn + 0.5) + U * (high - 0.8)], 0.22, 4)
			if int(s["step"]) > 0:
				k.bar(String(s["cloth"]), c - u * (hu + 0.3) + d * (hn + 0.62) + U * high * 0.45, c + u * (hu + 0.3) + d * (hn + 0.62) + U * high * 0.45, d, 0.7, 0.12)
		"panel", "painted":
			var painted := String(s["chest"]) == "painted"
			var field := "paint" if painted else wood
			for a2: float in [-1.0, 1.0]:
				for b2: float in [-1.0, 1.0]:
					k.turned(String(s["dark"]) if int(s["step"]) < 2 else metal, c + u * a2 * (hu - 0.6) + d * b2 * (hn - 0.5), U, [Vector2(0.5, 0.0), Vector2(0.85, 0.6), Vector2(0.6, 1.2)], 7)
			for f: Array in [[d, u, hu, hn], [-d, u, hu, hn], [u, d, hn, hu], [-u, d, hn, hu]]:
				var n: Vector3 = f[0]
				var a3: Vector3 = f[1]
				var half := float(f[2])
				var q := c + n * (float(f[3]) - 0.35)
				k.block(field, q, a3, U, n, -half, 1.0, half, high - 1.6, 0.25, 0.1, k.rnd(), 0.9)
				var m_of := 2 if half > 4.5 else 1
				for m in m_of:
					var x0 := lerpf(-half, half, float(m) / float(m_of)) + 0.9
					var x1 := lerpf(-half, half, float(m + 1) / float(m_of)) - 0.9
					k.block("paint2" if painted else wood, q + n * 0.28, a3, U, n, x0, 2.2, x1, high - 2.8, 0.25, 0.45, k.rnd(), 1.08)
					if n.is_equal_approx(d):
						_motif(q + n * 0.32 + a3 * (x0 + x1) * 0.5 + U * (high * 0.5 - 0.3), a3, U, n, (x1 - x0) * 0.72, (high - 5.0) * 0.8, "weld" if painted else metal)
			k.bar(field, c - u * (hu + 0.4) + U * (high - 1.1), c + u * (hu + 0.4) + U * (high - 1.1), U, hn + 0.35, 0.5, {"strips": 4, "segs": 2})
			k.block(metal, c + d * (hn + 0.1), u, U, d, -0.7, high - 3.6, 0.7, high - 1.2, 0.25, 0.15, 0.4)
		"dome":                                                    # a sea chest: staves over the top, iron about it, rings to carry it by
			h._chest(c, u, d, hu, hn, high - 2.6, wood, metal, false)
			for t2 in 7:
				var an := lerpf(0.12, PI - 0.12, (float(t2) + 0.5) / 7.0)
				var q2 := c + d * cos(an) * hn + U * (high - 3.4 + sin(an) * 2.9)
				k.bar(wood, q2 - u * (hu + 0.3), q2 + u * (hu + 0.3), (d * cos(an) + U * sin(an)).normalized(), hn * 0.26, 0.36, {"strips": 2})
			for x2: float in [-0.8, 0.0, 0.8]:
				var band: Array[Vector3] = []
				for t3 in 8:
					var an2 := PI * float(t3) / 7.0
					band.append(c + u * x2 * hu + d * cos(an2) * (hn + 0.4) + U * (high - 3.4 + sin(an2) * 3.35))
				for t4 in 7:
					k.bar(metal, band[t4], band[t4 + 1], ((band[t4] + band[t4 + 1]) * 0.5 - (c + u * x2 * hu + U * (high - 3.4))).normalized(), 0.5, 0.13)
			for a4: float in [-1.0, 1.0]:
				k.hoop(metal, c + u * a4 * (hu + 0.3) + U * high * 0.4, d, 0.95, 0.2, 9)
			_motif(c + d * (hn + 0.1) + U * (high * 0.32), u, U, d, hu * 1.0, high * 0.3, String(s["dark"]))
		_:                                                         # "stud": close boards set with rows of nails
			h._chest(c, u, d, hu, hn, high - 0.6, wood, metal)
			for row in 3:
				for i in maxi(3, roundi(hu * 1.1)):
					var x3 := lerpf(-hu + 0.8, hu - 0.8, (float(i) + 0.5 * float(row % 2)) / float(maxi(3, roundi(hu * 1.1))))
					k.turned(metal, c + u * x3 + d * (hn + 0.05) + U * (1.6 + (high - 5.4) * float(row) * 0.5), d, [Vector2(0.3, 0.0), Vector2(0.2, 0.22), Vector2(0.0, 0.3)], 6)


## The bed lies along its longer side; its head is at the back wall, or at the low end when it stands along the wall.
func _bed() -> void:
	var along := deep >= w
	var a := d if along else u
	var b := u if along else d
	var long := maxf(w, deep)
	var wide := minf(w, deep)
	var rest := clampf(high * 0.62, 3.6, 7.0)
	var wood := String(s["wood"])
	var step := int(s["step"])
	var c := o + b * wide * 0.5
	match String(s["bed"]):
		"boards":
			h._bed(o, a, b, long, wide, rest + 1.0, wood, String(s["cloth"]), String(s["cloth2"]) if step > 0 else "", 5.0 if step > 0 else 2.6, k.rnd() > 0.35)
			_motif(c + a * 1.1 + U * (rest + 3.4), b, U, a, wide * 0.7, 2.4, _metal() if step == 2 else String(s["dark"]))
			return
		"box":                                                     # boarded to the floor, a high end against the draught
			for side: float in [0.5, wide - 0.5]:
				k.bar(wood, o + b * side + U * (rest * 0.5 + 0.3), o + b * side + a * long + U * (rest * 0.5 + 0.3), b, rest * 0.5 + 0.2, 0.45, {"segs": 3, "strips": 3})
			for e: Array in [[0.5, rest + 6.5], [long - 0.5, rest + 1.6]]:
				k.block(wood, o + a * float(e[0]), b, U, a, 0.2, 0.2, wide - 0.2, float(e[1]), 0.4, 0.25, k.rnd())
				k.bar(String(s["dark"]), o + a * float(e[0]) + U * float(e[1]), o + a * float(e[0]) + b * wide + U * float(e[1]), U, 0.75, 0.5)
			_motif(c + a * 1.0 + U * (rest + 3.8), b, U, a, wide * 0.75, 2.8, _metal() if step == 2 else String(s["dark"]))
		"mat":                                                     # a low frame of poles, mats laid on it, a roll for the head
			rest = minf(rest, 3.4)
			for i in 5:
				k.rod(wood, [o + a * (0.6 + (long - 1.2) * float(i) / 4.0) + U * 1.0 + b * 0.2, o + a * (0.6 + (long - 1.2) * float(i) / 4.0) + U * 1.0 + b * (wide - 0.2)], 0.55, 6)
			for side2: float in [0.6, wide - 0.6]:
				k.rod(wood, [o + b * side2 + U * 2.0, o + b * side2 + a * long + U * 2.0], 0.6, 6)
			var slat := maxi(6, roundi(long / 1.3))
			for i2 in slat:
				k.bar("husk", o + a * (long * (float(i2) + 0.5) / float(slat)) + b * 0.5 + U * 2.7, o + a * (long * (float(i2) + 0.5) / float(slat)) + b * (wide - 0.5) + U * 2.7, U, long / float(slat) * 0.48, 0.3, {"t": k.rnd()})
			k.turned(String(s["cloth2"]), c + a * 3.0 - b * wide * 0.36 + U * 4.0, b, [Vector2(0.0, 0.0), Vector2(1.1, 0.2), Vector2(1.25, wide * 0.36), Vector2(1.1, wide * 0.72 - 0.2), Vector2(0.0, wide * 0.72)], 9)
			h._spread(String(s["cloth"]), o + a * (long * 0.4) + U * 4.1, a, b, long * 0.56, wide, 1.5, k.rnd() * 9.0, 1.0, String(s["cloth2"]))
			return
		"couch":                                                   # turned legs, a curved rest at the head
			for e2: float in [1.4, long - 1.4]:
				for side3: float in [1.0, wide - 1.0]:
					k.turned(_metal() if step == 2 else wood, o + a * e2 + b * side3, U, [Vector2(0.6, 0.0), Vector2(0.95, 0.9), Vector2(0.5, 1.5), Vector2(1.0, rest * 0.5), Vector2(0.5, rest * 0.8), Vector2(0.9, rest)], 8)
			for side4: float in [0.8, wide - 0.8]:
				k.bar(wood, o + b * side4 + U * rest, o + b * side4 + a * long + U * rest, U, 0.6, 0.8, {"segs": 3})
			for i3 in 4:
				var f := float(i3) / 3.0
				var q := o + a * (0.9 - 0.9 * f * f) + U * (rest + 0.6 + 4.4 * f)
				k.bar(wood, q + b * 0.4, q + b * (wide - 0.4), (a + U * (0.2 + f)).normalized(), 0.9, 0.35)
		_:                                                         # "hides": a broad low box, furs over it
			rest = minf(rest, 4.6)
			for side5: float in [0.6, wide - 0.6]:
				k.bar(wood, o + b * side5 + U * rest * 0.5, o + b * side5 + a * long + U * rest * 0.5, b, rest * 0.5, 0.55, {"segs": 3, "strips": 2})
			k.bar(wood, o + a * (long - 0.5) + U * rest * 0.5, o + a * (long - 0.5) + b * wide + U * rest * 0.5, a, rest * 0.5, 0.5)
			h._lump("straw", c + a * long * 0.5 + U * (rest - 0.5), _half(wide * 0.5 - 0.8, 1.3, long * 0.5 - 0.8) if along else _half(long * 0.5 - 0.8, 1.3, wide * 0.5 - 0.8), 0.3, 0.0, 0.9, 4, 18)
			for f2 in 3:
				var at := c + a * (long * (0.34 + 0.23 * float(f2))) + b * k.between(-0.8, 0.8) + U * (rest + 0.9 + 0.3 * float(f2))
				var r := _half(wide * 0.52, 0.8, long * 0.21) if along else _half(long * 0.21, 0.8, wide * 0.52)
				h._lump("fur" if f2 != 1 or step == 0 else String(s["cloth"]), at, r, 0.62, k.between(-0.14, 0.14), k.between(0.85, 1.1), 4, 14)
			h._lump("fur", c + a * 3.2 + U * (rest + 1.5), _half(wide * 0.36, 1.2, 2.0) if along else _half(2.0, 1.2, wide * 0.36), 0.6, 0.0, 1.15, 4, 12)
			return
	h._lump("ticking", c + a * long * 0.5 + U * (rest - 0.2), _half(wide * 0.5 - 0.9, 1.45, long * 0.5 - 1.0) if along else _half(long * 0.5 - 1.0, 1.45, wide * 0.5 - 0.9), 0.25, 0.0, 0.95, 5, 18)
	h._lump("linen", c + a * 4.0 + U * (rest + 1.7), _half(wide * 0.34, 1.1, 2.2) if along else _half(2.2, 1.1, wide * 0.34), 0.55, k.between(-0.1, 0.1))
	h._spread(String(s["cloth"]), o + a * (long * 0.36) + b * 0.9 + U * (rest + 2.3), a, b, long * 0.6, wide - 1.8, 1.6, k.rnd() * 9.0, 1.0, String(s["cloth2"]) if step > 0 else "")


## Two beds, one over the other, and the way up.
func _bunk() -> void:
	var was := high
	var base := o
	high = minf(was * 0.4, 9.0)
	var keep := String(s["bed"])
	s = s.duplicate()
	s["bed"] = "box"
	_bed()
	o = base + U * was * 0.52
	_bed()
	s["bed"] = keep
	o = base
	high = was
	for i: float in [0.6, w - 0.6]:
		for j: float in [0.6, deep - 0.6]:
			k.bar(String(s["wood"]), _p(i, j, 0.0), _p(i, j, high), u, 0.75, 0.75, {"segs": 4})
	var out := d if deep < w else u
	var face := o + (d * deep if deep < w else u * w) + (u * (w - 5.5) if deep < w else d * (deep - 5.5))
	var b := u if deep < w else d
	for r in 4:
		k.bar(String(s["wood"]), face + U * was * (0.14 + 0.13 * float(r)) + out * 0.3, face + b * 4.5 + U * was * (0.14 + 0.13 * float(r)) + out * 0.3, U, 0.5, 0.4)


func _bedroll() -> void:
	var c := _p(w * 0.5, deep * 0.5, 0.0)
	h._lump(String(s["cloth"]), c + U * 0.7, _half(w * 0.5, 0.8, deep * 0.5), 0.35, 0.0, 0.95, 4, 16)
	h._lump("fur", c + U * 1.5, _half(w * 0.4, 0.7, deep * 0.34), 0.5, k.between(-0.2, 0.2), 1.0, 4, 14)


func _barrel() -> void:
	_vessel(_p(w * 0.5, deep * 0.5, 0.0), minf(w, deep) * 0.5, high, k.rnd())


## One that stands at `c`, as big as `r` and `tall`.
func _vessel(c: Vector3, r: float, tall: float, t: float) -> void:
	match String(s["barrel"]):
		"cask":
			k.cask(c, U, tall - 0.3, r, k.between(0.86, 1.08))
			if t > 0.6:                                              # its cloth tied over it, or a dipper left on the lid
				k.turned("linen", c + U * (tall - 1.2), U, [Vector2(r * 0.94, 0.0), Vector2(r * 0.9, 1.3), Vector2(0.0, 1.5)], 12, 0.05)
				k.hoop("cord", c + U * (tall - 0.9), U, r * 0.95, 0.2, 12)
			elif t > 0.3:
				k.rod("table", [c + U * (tall - 0.1) - u * r * 0.5, c + U * (tall + 0.2) + u * r * 0.9 + d * 0.6], 0.25, 5)
				k.turned("table", c + U * (tall - 0.3) - u * r * 0.55, U, [Vector2(0.9, 0.0), Vector2(1.1, 1.0), Vector2(0.9, 1.0), Vector2(0.0, 0.3)], 8)
		"jar":                                                     # a great pot, its shoulder painted
			k.turned("clay", c, U, [Vector2(r * 0.42, 0.0), Vector2(r * 0.78, tall * 0.2), Vector2(r, tall * 0.5), Vector2(r * 0.86, tall * 0.74), Vector2(r * 0.44, tall * 0.88), Vector2(r * 0.56, tall), Vector2(r * 0.36, tall), Vector2(r * 0.3, tall * 0.9), Vector2(0.0, tall * 0.88)], 16, 0.04, t)
			for y: float in [0.58, 0.68]:
				k.hoop(String(s["cloth"]) if int(s["step"]) > 0 else "char", c + U * tall * y, U, r * (1.0 if y < 0.6 else 0.93), 0.2, 16)
			for a: float in [-1.0, 1.0]:
				k.rod("clay", [c + u * a * r * 0.5 + U * tall * 0.9, c + u * a * r * 0.95 + U * tall * 0.88, c + u * a * r * 0.92 + U * tall * 0.72], 0.36, 5)
		"hamper":
			_weave("willow" if String(s["wood"]) != "reed" else "reed", c, r * 0.94, r * 0.94, tall * 0.84, true)
			h._lump("willow", c + U * tall * 0.86, Vector3(r, 1.1, r), 0.9, 0.0, 0.92, 4, 14)
			k.hoop("cord", c + U * tall * 0.97, u, 0.9, 0.2, 8)
		_:                                                         # "skin": a leather sack in a frame of sticks, a churn in it
			h._lump("leather", c + U * tall * 0.42, Vector3(r * 0.9, tall * 0.42, r * 0.9), 0.85, t, 1.25, 8, 14)
			for i in 3:
				var an := TAU * (float(i) + t) / 3.0
				k.rod(String(s["wood"]), [c + Vector3(cos(an), 0, sin(an)) * r * 0.98, c - Vector3(cos(an), 0, sin(an)) * r * 0.3 + U * tall * 1.05], 0.35, 5)
			k.hoop("cord", c + U * tall * 0.78, U, r * 0.5, 0.25, 10)


func _barrels() -> void:
	var n_of := maxi(1, roundi(w / maxf(deep, 1.0)))
	var r := minf(w / float(n_of), deep) * 0.5
	for i in n_of:
		var f := k.between(0.82, 1.0)
		_vessel(_p(w * (float(i) + 0.5) / float(n_of), deep * 0.5, 0.0), r * lerpf(f, 1.0, 0.5), high * f, k.rnd())


func _hearth() -> void:
	var c := _p(w * 0.5, deep * 0.5, 0.0)
	var r := minf(w, deep) * 0.5
	var form := String(s["hearth"])
	var fire := c + U * 0.5
	match form:
		"stones":
			var n_of := 13
			for i in n_of:
				var an := TAU * float(i) / float(n_of) + k.between(-0.08, 0.08)
				h._lump("stone", c + Vector3(cos(an), 0, sin(an)) * (r - 0.9) + U * 0.7, Vector3(k.between(1.0, 1.5), k.between(0.9, 1.5), k.between(0.9, 1.3)), 0.7, -an, k.between(0.75, 1.0), 4, 7)
		"slabs":
			for i2 in 4:
				var way := [u, d, -u, -d][i2] as Vector3
				var side := [d, u, d, u][i2] as Vector3
				k.bar("stone", c + way * (r - 0.9) - side * r + U * 0.9, c + way * (r - 0.9) + side * r + U * 0.9, way, 1.2, 0.8, {"segs": 3, "edge": 0.3, "wob": 0.1})
		"clay":
			k.turned("clay", c, U, [Vector2(r, 0.0), Vector2(r * 0.96, 1.8), Vector2(r * 0.8, 2.4), Vector2(r * 0.7, 1.4), Vector2(0.0, 0.7)], 18, 0.05)
			for i3 in 3:
				var an3 := TAU * (float(i3) + 0.3) / 3.0
				h._lump("clay", c + Vector3(cos(an3), 0, sin(an3)) * r * 0.62 + U * 2.4, Vector3(0.9, 1.3, 0.9), 0.8, 0.0, 0.85, 4, 8)
		_:                                                         # "brazier"
			var metal := _metal() if _metal() != "cord" else "wrought"  # theme-lint: ok (a stuff to draw in)
			fire = c + U * 4.6
			k.turned(metal, c + U * 3.2, U, [Vector2(r * 0.3, 0.0), Vector2(r * 0.72, 0.9), Vector2(r * 0.84, 2.2), Vector2(r * 0.74, 2.2), Vector2(r * 0.6, 1.2), Vector2(0.0, 0.8)], 16, 0.03)
			for i4 in 3:
				var an4 := TAU * float(i4) / 3.0 + 0.5
				var out := Vector3(cos(an4), 0, sin(an4))
				k.rod(metal, [c + out * r * 0.9, c + out * r * 0.55 + U * 1.8, c + out * r * 0.72 + U * 4.2], 0.35, 5)
			k.hoop(metal, c + U * 1.5, U, r * 0.58, 0.2, 14)
	var bed := r * (0.56 if form == "brazier" else 0.68)
	h._lump("ash", fire + U * 0.1, Vector3(bed, 0.5, bed), 0.9, 0.0, 0.8, 3, 12)
	for i5 in 9:
		var an5 := k.between(0.0, TAU)
		k.turned("coal", fire + Vector3(cos(an5), 0, sin(an5)) * bed * k.between(0.1, 0.8) + U * 0.5, U, [Vector2(0.6, 0.0), Vector2(0.4, 0.5), Vector2(0.0, 0.6)], 5, 0.2, -1.0, 1.0, true)
	for i6 in 4:
		var an6 := TAU * (float(i6) + k.between(0.0, 0.5)) / 4.0
		var out2 := Vector3(cos(an6), 0, sin(an6))
		k.rod("char" if i6 % 2 == 0 else "bark", [fire + out2 * bed * 0.95 + U * 0.5, fire - out2 * bed * 0.12 + U * 2.1], 0.62, 6, 0.9)
	for i7 in 3:
		k.burn(fire + Vector3(k.between(-1, 1), 0, k.between(-1, 1)) * bed * 0.35 + U * 1.2, k.between(1.9, 3.0))
	if form != "brazier" and high > 2.5 or int(s["step"]) > 0 and form != "brazier":      # three legs over it, and supper
		for i8 in 3:
			var an8 := TAU * float(i8) / 3.0 + 0.2
			k.rod("wrought", [c + Vector3(cos(an8), 0, sin(an8)) * r * 0.9, c + U * 13.0], 0.28, 5)  # theme-lint: ok (a stuff to draw in)
		k.rod("wrought", [c + U * 13.0, c + U * 9.6], 0.14, 4)  # theme-lint: ok (a stuff to draw in)
		k.turned("wrought", c + U * 5.0, U, [Vector2(1.0, 0.0), Vector2(2.3, 0.9), Vector2(2.6, 2.4), Vector2(2.1, 3.7), Vector2(2.4, 4.1), Vector2(1.9, 4.1), Vector2(1.7, 3.3), Vector2(0.0, 3.1)], 12, 0.02)  # theme-lint: ok (a stuff to draw in)
		k.rod("wrought", [c + U * 9.0 - u * 2.3, c + U * 9.8, c + U * 9.0 + u * 2.3], 0.16, 4)  # theme-lint: ok (a stuff to draw in)


## What is stood before a customer: its front, its board, and on good ones the people's mark.
func _counter() -> void:
	var wood := String(s["wood"])
	var top := high
	var long_u := w >= deep
	var a := u if long_u else d
	var b := d if long_u else u
	var long := maxf(w, deep)
	var wide := minf(w, deep)
	var c := o + a * long * 0.5 + b * wide * 0.5
	match String(s["counter"]):
		"masonry":
			for side: float in [-1.0, 1.0]:
				k.masonry("stone" if int(s["step"]) < 2 else "lime", c + b * side * (wide * 0.5 - 0.7), a, U, b * side, -long * 0.5 + 0.5, 0.0, long * 0.5 - 0.5, top - 1.4, 3.2)
				k.masonry("stone" if int(s["step"]) < 2 else "lime", c + a * side * (long * 0.5 - 0.7), b, U, a * side, -wide * 0.5 + 0.5, 0.0, wide * 0.5 - 0.5, top - 1.4, 3.2)
			k.bar("stone", c - a * long * 0.5 + U * (top - 0.7), c + a * long * 0.5 + U * (top - 0.7), U, wide * 0.5, 0.7, {"segs": 4, "edge": 0.35})
		"slab":                                                    # one great split trunk on two butts
			for e: float in [-0.34, 0.34]:
				k.cask(c + a * long * e, U, top - 2.2, minf(wide * 0.46, 5.0), 0.85)
			k.bar(wood, c - a * long * 0.5 + U * (top - 1.1), c + a * long * 0.5 + U * (top - 1.1), U, wide * 0.5, 1.1, {"segs": 6, "strips": 6, "wob": 0.35, "edge": 0.5})
		"panels":
			for side2: float in [-1.0, 1.0]:
				var q := c + b * side2 * (wide * 0.5 - 0.8)
				k.block(String(s["dark"]), q, a, U, b * side2, -long * 0.5 + 0.4, 0.0, long * 0.5 - 0.4, top - 1.4, 0.2, 0.1, 0.5)
				var n_of := maxi(1, roundi(long / 9.0))
				for i in n_of:
					k.block(wood, q + b * side2 * 0.3, a, U, b * side2, lerpf(-long * 0.5, long * 0.5, float(i) / float(n_of)) + 1.0, 1.4, lerpf(-long * 0.5, long * 0.5, float(i + 1) / float(n_of)) - 1.0, top - 2.8, 0.3, 0.5, k.rnd())
			for e2: float in [-1.0, 1.0]:
				k.block(wood, c + a * e2 * (long * 0.5 - 0.6), b, U, a * e2, -wide * 0.5 + 0.6, 0.0, wide * 0.5 - 0.6, top - 1.4, 0.2, 0.2, k.rnd())
			k.bar(wood, c - a * long * 0.5 + U * (top - 0.7), c + a * long * 0.5 + U * (top - 0.7), U, wide * 0.5, 0.7, {"segs": 4, "strips": 5, "edge": 0.35})
		_:                                                         # "boards"
			var n2 := maxi(2, roundi(long / 3.4))
			for side3: float in [-1.0, 1.0]:
				for i2 in n2:
					var at := c + a * (long * ((float(i2) + 0.5) / float(n2) - 0.5)) + b * side3 * (wide * 0.5 - 1.0)
					k.bar(wood, at, at + U * (top - 1.3), b * side3, long / float(n2) * 0.5 - 0.07, 0.4, {"segs": 2, "strips": 3, "t": k.rnd()})
				k.bar(String(s["dark"]), c + b * side3 * (wide * 0.5 - 0.6) - a * (long * 0.5 - 0.3) + U * 1.1, c + b * side3 * (wide * 0.5 - 0.6) + a * (long * 0.5 - 0.3) + U * 1.1, b * side3, 1.0, 0.3)
			for e3: float in [-1.0, 1.0]:
				k.block(wood, c + a * e3 * (long * 0.5 - 0.7), b, U, a * e3, -wide * 0.5 + 0.8, 0.0, wide * 0.5 - 0.8, top - 1.3, 0.3, 0.2, k.rnd())
			k.bar(wood, c - a * long * 0.5 + U * (top - 0.7), c + a * long * 0.5 + U * (top - 0.7), U, wide * 0.5, 0.65, {"segs": 4, "strips": 5, "edge": 0.3, "wob": 0.1})
	_motif(c + b * (wide * 0.5 - 0.3) + U * (top - 4.0), a, U, b, long * 0.8, 2.2, _metal() if int(s["step"]) == 2 else String(s["dark"]))


func _crate() -> void:
	_case(_p(w * 0.5, deep * 0.5, 0.0), w * 0.5, deep * 0.5, high, k.rnd())


func _case(c: Vector3, hi: float, hj: float, tall: float, t: float) -> void:
	if String(s["crate"]) == "hamper":
		_weave("willow" if t < 0.6 else "reed", c, hi * 0.94, hj * 0.94, tall * (0.8 if t < 0.5 else 0.66))
		if t < 0.5:
			h._lump("willow", c + U * tall * 0.84, _half(hi, tall * 0.13, hj), 0.35, 0.0, 0.9, 4, 14)
			k.rod("cord", [c - u * (hi + 0.2) + U * tall * 0.3, c - u * hi * 0.9 + U * tall, c + u * hi * 0.9 + U * tall, c + u * (hi + 0.2) + U * tall * 0.3], 0.24, 4)
		else:
			_filled(c + U * tall * 0.6, hi * 0.8, hj * 0.8, t)
		return
	var wood := "weather" if int(s["step"]) < 2 else String(s["wood"])
	var n_of := maxi(2, roundi(tall / 3.0))
	for f: Array in [[d, u, hi, hj], [-d, u, hi, hj], [u, d, hj, hi], [-u, d, hj, hi]]:
		var n: Vector3 = f[0]
		var a: Vector3 = f[1]
		var q := c + n * (float(f[3]) - 0.45)
		for i in n_of:
			var y := tall * (float(i) + 0.5) / float(n_of)
			k.bar(wood, q - a * (float(f[2]) - 0.1) + U * y, q + a * (float(f[2]) - 0.1) + U * y, n, tall / float(n_of) * 0.5 - 0.16, 0.28, {"strips": 2, "t": k.rnd()})
		for e: float in [-1.0, 1.0]:
			k.bar(wood, q + a * e * (float(f[2]) - 0.8) + n * 0.45, q + a * e * (float(f[2]) - 0.8) + n * 0.45 + U * tall, n, 0.7, 0.28)
		k.plain("dark", q - n * 0.4 - a * float(f[2]) * 0.95 + U * 0.3, q - n * 0.4 + a * float(f[2]) * 0.95 + U * 0.3, q - n * 0.4 + a * float(f[2]) * 0.95 + U * (tall - 0.3), q - n * 0.4 - a * float(f[2]) * 0.95 + U * (tall - 0.3), n)
	if t < 0.55:
		for l in 4:
			k.bar(wood, c - u * hi + d * hj * (float(l) - 1.5) * 0.5 + U * (tall - 0.2), c + u * hi + d * hj * (float(l) - 1.5) * 0.5 + U * (tall - 0.2), U, hj * 0.24, 0.28, {"strips": 2, "t": k.rnd()})
	else:
		_filled(c + U * (tall - 1.6), hi - 1.0, hj - 1.0, t)


## What an open crate or a basket holds: roots, apples, straw with bottles in it, folded cloth.
func _filled(c: Vector3, hi: float, hj: float, t: float) -> void:
	var what := int(t * 97.0) % 4
	h._lump("straw" if what != 3 else "linen", c, _half(hi, 0.8, hj), 0.35, 0.0, 0.7, 3, 14)
	for i in 14:
		var q := c + u * k.between(-hi, hi) * 0.78 + d * k.between(-hj, hj) * 0.78 + U * k.between(0.5, 1.2)
		match what:
			0: k.turned("apple", q, U, [Vector2(0.0, 0.0), Vector2(0.85, 0.35), Vector2(0.95, 0.95), Vector2(0.5, 1.5), Vector2(0.0, 1.4)], 7)
			1: k.turned("onion", q, U, [Vector2(0.0, 0.0), Vector2(0.9, 0.5), Vector2(0.75, 1.1), Vector2(0.15, 1.7), Vector2(0.0, 1.9)], 7)
			2:
				if i % 3 == 0:
					k.bottle(q - U * 0.6, ["green", "brown", "blue"][i % 2], i % 3, 0.8)
			3:
				if i < 5:
					k.bar(["linen", String(s["cloth"]), String(s["cloth2"])][i % 3], c - u * hi * 0.8 + d * hj * (float(i) - 2.0) * 0.36 + U * (0.9 + 0.2 * float(i % 2)), c + u * hi * 0.8 + d * hj * (float(i) - 2.0) * 0.36 + U * (0.9 + 0.2 * float(i % 2)), U, hj * 0.17, 0.5)


func _crates() -> void:
	var half := minf(deep * 0.5, w * 0.25)
	_case(_p(w * 0.27, deep * 0.5, 0.0), w * 0.25, half, high * 0.56, k.rnd())
	_case(_p(w * 0.75, deep * 0.46, 0.0), w * 0.23, half * 0.92, high * 0.48, k.rnd())
	_case(_p(w * 0.34, deep * 0.48, high * 0.57), w * 0.2, half * 0.8, high * 0.4, k.rnd())


## The light a house can afford.
func _candle() -> void:
	var c := _p(w * 0.5, deep * 0.5, 0.0)
	match String(s["candle"]):
		"tallow", "dish":
			if high > 9.0:                                           # it stands on the floor: an iron tree
				_tree(c, "wrought")  # theme-lint: ok (a stuff to draw in)
			elif String(s["candle"]) == "tallow":
				k.candle(c, maxf(high - 1.8, 1.6))
			else:
				for i in 3:
					var an := TAU * float(i) / 3.0 + k.rnd()
					k.candle(c + Vector3(cos(an), 0, sin(an)) * minf(1.2, w * 0.3), maxf((high - 1.8) * k.between(0.5, 1.0), 1.2), i == 0)
		"rush":                                                    # a rush dipped in fat, held in iron jaws
			k.turned("table", c, U, [Vector2(1.3, 0.0), Vector2(1.1, 0.9), Vector2(0.3, 1.1), Vector2(0.0, 1.1)], 8)
			var up := maxf(high - 1.5, 3.0)
			k.rod("wrought", [c + U * 1.0, c + U * up], 0.22, 5)  # theme-lint: ok (a stuff to draw in)
			k.rod("straw", [c + U * (up - 0.3) - u * 1.8, c + U * (up + 0.4) + u * 1.4], 0.17, 4)
			k.burn(c + U * (up + 0.5) + u * 1.5, 0.8)
		"lamp":                                                    # oil in a dish with a beak
			var foot := maxf(high - 3.0, 0.0)
			if foot > 3.0:
				k.turned(_metal() if _metal() != "cord" else "clay", c, U, [Vector2(1.9, 0.0), Vector2(1.5, 0.6), Vector2(0.4, 1.2), Vector2(0.35, foot * 0.5), Vector2(0.7, foot * 0.55), Vector2(0.35, foot * 0.62), Vector2(0.4, foot), Vector2(1.2, foot + 0.3)], 9)
			else:
				foot = 0.0
			var stuff := "clay" if _metal() in ["cord", "wrought"] else _metal()  # theme-lint: ok (a stuff to draw in)
			k.turned(stuff, c + U * foot, U, [Vector2(0.9, 0.0), Vector2(1.5, 0.7), Vector2(1.2, 1.4), Vector2(0.4, 1.5), Vector2(0.0, 1.3)], 11)
			k.rod(stuff, [c + U * (foot + 0.8) + u * 1.1, c + U * (foot + 1.2) + u * 2.3], 0.45, 6)
			k.hoop(stuff, c + U * (foot + 0.9) - u * 1.7, d, 0.6, 0.18, 8)
			k.burn(c + U * (foot + 1.5) + u * 2.35, 1.0)
		_:                                                         # "stand"
			_tree(c, _metal() if _metal() != "cord" else "wrought")  # theme-lint: ok (a stuff to draw in)


func _tree(c: Vector3, metal: String) -> void:
	var up := maxf(high - 3.0, 2.0)
	for i in 3:
		var an := TAU * (float(i) + 0.25) / 3.0
		k.rod(metal, [c + Vector3(cos(an), 0, sin(an)) * minf(2.4, w * 0.45), c + U * minf(1.4, up * 0.3)], 0.3, 5)
	k.rod(metal, [c + U * 0.8, c + U * up], 0.3, 6)
	for i2 in 3:
		var an2 := TAU * float(i2) / 3.0
		var at := c + Vector3(cos(an2), 0, sin(an2)) * minf(2.0, w * 0.4) + U * up
		k.rod(metal, [c + U * (up - 1.2), at - U * 0.9, at], 0.22, 5)
		k.candle(at, k.between(1.4, 2.4))


func _seat() -> void:
	var c := _p(w * 0.5, deep * 0.5, 0.0)
	var r := minf(w, deep) * 0.5
	var wood := String(s["wood"])
	match String(s["seat"]):
		"three":
			k.turned(wood, c + U * (high - 1.1), U, [Vector2(0.0, 0.0), Vector2(r * 0.82, 0.0), Vector2(r * 0.9, 0.5), Vector2(r * 0.82, 1.05), Vector2(0.0, 0.92)], 12, 0.08)
			for i in 3:
				var an := TAU * (float(i) + k.rnd() * 0.3) / 3.0
				var out := Vector3(cos(an), 0, sin(an))
				k.rod(String(s["dark"]), [c + out * r * 0.88, c + out * r * 0.5 + U * (high - 0.9)], 0.45, 6)
		"log":                                                     # a round of a trunk, its bark on, a hide over it
			k.turned("bark", c, U, [Vector2(r * 0.95, 0.0), Vector2(r * 0.88, high * 0.5), Vector2(r * 0.9, high - 0.4)], 12, 0.1)
			k.turned("cut", c + U * (high - 0.5), U, [Vector2(r * 0.9, 0.0), Vector2(r * 0.84, 0.35), Vector2(0.0, 0.4)], 12, 0.02)
			for i2 in 3:
				k.hoop("bark", c + U * (high - 0.08), U, r * (0.22 + 0.2 * float(i2)), 0.07, 12, 1.2)
			if k.rnd() > 0.5 or int(s["step"]) == 2:
				h._lump("fur", c + U * (high + 0.1), Vector3(r, 0.5, r * 0.8), 0.7, k.rnd() * 3.0, 1.0, 4, 12)
		"box":                                                     # a joined stool: four legs, a rail
			k.bar(wood, c - u * r * 0.95 + U * (high - 0.5), c + u * r * 0.95 + U * (high - 0.5), U, r * 0.8, 0.5, {"strips": 4, "edge": 0.3})
			for a: float in [-1.0, 1.0]:
				for b: float in [-1.0, 1.0]:
					k.turned(wood, c + u * a * r * 0.7 + d * b * r * 0.55, U, [Vector2(0.5, 0.0), Vector2(0.75, 0.6), Vector2(0.45, 1.4), Vector2(0.75, high * 0.55), Vector2(0.6, high - 1.0)], 7)
				k.bar(wood, c + d * a * r * 0.55 - u * r * 0.7 + U * 1.6, c + d * a * r * 0.55 + u * r * 0.7 + U * 1.6, d, 0.35, 0.3)
			if int(s["step"]) == 2:
				h._lump(String(s["cloth"]), c + U * (high + 0.5), _half(r * 0.8, 0.8, r * 0.66), 0.4)
		"folding":
			for b2: float in [-1.0, 1.0]:
				for a2: float in [-1.0, 1.0]:
					k.bar(wood, c + d * b2 * r * 0.66 - u * a2 * r * 0.8, c + d * b2 * r * 0.66 + u * a2 * r * 0.8 + U * (high - 0.5), d, 0.4, 0.3, {"segs": 2})
			for a3: float in [-1.0, 1.0]:
				k.rod(wood, [c + u * a3 * r * 0.8 - d * r * 0.8 + U * (high - 0.4), c + u * a3 * r * 0.8 + d * r * 0.8 + U * (high - 0.4)], 0.42, 6)
			for i3 in 6:
				var f0 := float(i3) / 6.0
				var f1 := float(i3 + 1) / 6.0
				var q0 := c + u * lerpf(-0.8, 0.8, f0) * r + U * (high - 0.4 - 1.3 * sin(f0 * PI))
				var q1 := c + u * lerpf(-0.8, 0.8, f1) * r + U * (high - 0.4 - 1.3 * sin(f1 * PI))
				k.bar("leather", q0, q1, U, r * 0.62, 0.12)
		"cushion":
			var n_of := 2 if high > 4.0 else 1
			for i4 in n_of:
				h._lump(String(s["cloth"]) if i4 % 2 == 0 else String(s["cloth2"]), c + U * (high * (float(i4) + 0.5) / float(n_of)), Vector3(r * 0.95, high * 0.52 / float(n_of), r * 0.95), 0.55, k.rnd(), 1.0, 5, 16)
		"woven":
			_weave(wood, c, r * 0.86, r * 0.86, high - 0.8, true)
			k.turned("husk", c + U * (high - 0.9), U, [Vector2(r * 0.94, 0.0), Vector2(r * 0.9, 0.7), Vector2(0.0, 0.5)], 14, 0.06)
		_:                                                         # "block": hewn stone, a pad on it
			k.bar("stone", c, c + U * (high - 0.4), u, r * 0.85, r * 0.85, {"segs": 2, "edge": 0.5, "wob": 0.08})
			h._lump(String(s["cloth"]), c + U * (high - 0.1), _half(r * 0.8, 0.6, r * 0.8), 0.35)
