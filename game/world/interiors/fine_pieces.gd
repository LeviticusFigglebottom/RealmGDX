class_name FinePieces
extends RefCounted
## The furniture of every house of every people, drawn in the grain of the Flagon's hall. A builder sets a piece down as it always did, in
## voxels: that stays its body. What one sees is drawn here, in the same box: this KIND of thing, as this people makes it, as far as its
## owner's means go, and by the house's own seed, so that no two houses have the same one.
## The peoples' manners are data (interiors/piece_manners.json). No place and no person is ever asked for.
##
## draw(k, kind, box, style): `box` {o: the back corner on the floor, u: along the piece, d: out of its wall, w, deep, high}, in voxels of
## the prefab; `style` of(people, wealth, seed). has(kind): whether it has a drawing of its own here. Every other thing is made of the boxes its
## builder set it down in (`box.boxes`, FineRooms.mark), each in the stuff and by the hand of this people: _rest. What one sits or lies on is at
## `box.flat`, as the body has it.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const Upper := preload("res://world/grammar/flagon_upper.gd")
const FlagonLook := preload("res://world/grammar/flagon_look.gd")
const _Theme := preload("res://themes/theme_data.gd")
const TABLE := "interiors/piece_manners.json"
const U := Vector3.UP

## The builders' names for one and the same thing.
const SAME := {"chest": "chest", "strongbox": "chest", "bed": "bed", "pallet_bed": "bed", "berth": "bed", "bunk": "bunk", "bunk_bed": "bunk", "bedroll": "bedroll", "barrel": "barrel", "keg": "barrel",
	"barrels": "barrels", "casks": "barrels", "interior_hearth": "hearth", "counter": "counter", "bar": "counter", "crate": "crate", "crates": "crates", "candle": "candle", "candles": "candle",
	"block": "seat", "stool": "seat", "table": "table", "trestle_table": "table", "bench": "bench", "pew": "bench", "shelf": "shelf", "sacks": "sacks", "sack": "sacks", "small_sack": "sacks",
	"jars": "jars", "jar": "jars", "pot": "jars", "basket": "basket", "lampstand": "candle"}
const ROLES := {
	"weather": ["#6b5138", "#775b40", "#5f4731", "#80664a"],  # theme-lint: ok (house stuff)
	"bog": ["#3b2c20", "#463526", "#33261c"],  # theme-lint: ok (house stuff)
	"willow": ["#8a7148", "#977d52", "#7c653f"],  # theme-lint: ok (house stuff)
	"reed": ["#8a7c55", "#958660", "#7c6f4c"],  # theme-lint: ok (house stuff)
	"pine": ["#a37a4a", "#b08654", "#946d40"],  # theme-lint: ok (house stuff)
	"cedar": ["#7e4a30", "#8b5538", "#714129"],  # theme-lint: ok (house stuff)
	"clay": ["#a4714c", "#94643f", "#b07d57"],  # theme-lint: ok (house stuff)
	"lime": ["#c6b797", "#b9a988"],  # theme-lint: ok (house stuff)
	"paint": ["#a5502c", "#96472a"],  # theme-lint: ok (house stuff)
	"paint2": ["#2f6a62", "#2a5f58"],  # theme-lint: ok (house stuff)
	"char": ["#1d1712", "#2a211a"],  # theme-lint: ok (house stuff)
	"crust": ["#9a5f26", "#ad7030", "#86501f", "#b98040"],  # theme-lint: ok (house stuff)
	"sacking": ["#a08a63", "#937d57", "#ab966f"],  # theme-lint: ok (house stuff)
	"sand": ["#a08a62", "#94805a"],  # theme-lint: ok (house stuff)
	"water": ["#2c3a3c"],  # theme-lint: ok (house stuff)
	"tin": ["#8d8a82", "#7a776f"],  # theme-lint: ok (house stuff)
	"brick": ["#8a4a34", "#7c4230", "#96553c"],  # theme-lint: ok (house stuff)
	"glaze": ["#3f6f63", "#4a7c6e", "#35635a"],  # theme-lint: ok (house stuff)
	"husk": ["#a8934f", "#b5a05c", "#968244"],  # theme-lint: ok (house stuff)
}
## What the builders' stuffs are in a house's own: "wood", "dark", "metal", "cloth", "cloth2" are the style's, the rest a stuff to draw in.
const STUFF := {
	&"plank": "wood", &"dplank": "wood", &"wood": "wood", &"oak": "dark", &"doak": "dark", &"dtimber": "dark", &"timber": "dark", &"iron": "metal", &"steel": "metal", &"dstone": "stone", &"stone": "stone",  # theme-lint: ok (stuffs)
	&"cobble": "stone", &"ashlar": "stone", &"found": "stone", &"soot": "char", &"char": "char", &"dark": "char", &"rope": "cord", &"belt": "leather", &"leather": "leather",  # theme-lint: ok (stuffs)
	&"linen": "linen", &"canvas": "linen", &"whitewash": "chalk", &"straw": "straw", &"hay": "straw", &"thatch": "straw", &"rug": "cloth", &"rpaint": "madder", &"paint": "madder", &"tunic": "woad",  # theme-lint: ok (stuffs)
	&"bluewash": "woad", &"ochre": "jar", &"sand": "jar", &"ember": "ember", &"lamp": "lamp", &"fur": "fur", &"moss": "moss", &"leaf": "herb"}  # theme-lint: ok (stuffs)
const SOFT: Array[String] = ["linen", "straw", "madder", "woad", "fur", "moss", "herb", "russet", "weld"]
const KINDS := {"lime": 2.0, "clay": 2.0, "paint": 3.0, "paint2": 3.0, "char": 2.0, "husk": 7.0, "crust": 8.0, "sacking": 7.0, "water": 5.0, "sand": 2.0, "tin": 4.0, "brick": 2.0, "glaze": 5.0}      # theme-lint: ok (a stuff to draw in)

var k: FineCraft
var h := Upper.new()
var s: Dictionary              # the style
var o: Vector3
var u: Vector3
var d: Vector3
var w: float
var deep: float
var high: float
var flat := 0.0                # how high one sits or lies on it, or a thing stands on it; the whole height where nobody told
var boxes := PackedInt32Array()      # the body it is drawn over (FineRooms.mark), in the voxels of the volume
var at := Vector3.ZERO         # ... which stands here in the prefab
var solid: Array[AABB] = []    # what stands higher here than its body does: one is to walk against it all the same (voxels of the prefab)
var stuff := {}                # a voxel's id (a word) -> [its stuff, its colour]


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
		var forms: Array = m.get("%s_%d" % [key2, step], m[key2])      # (some things only the poor or the rich have)
		out[key2] = String(forms[posmod(hash([seed, key2]), forms.size())])
	return out


static func draw(c: FineCraft, kind: String, box: Dictionary, style: Dictionary) -> Array[AABB]:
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
	me.flat = float(box.get("flat", me.high))
	me.boxes = box.get("boxes", me.boxes)
	me.at = box.get("at", Vector3.ZERO)
	me.stuff = box.get("stuff", {})
	c._k = posmod(hash([style["seed"], kind, roundi(me.o.x), roundi(me.o.y), roundi(me.o.z)]), 1 << 20)
	if me._suits(thing(kind)):
		me.call("_" + thing(kind))
	else:
		me._rest(-INF)
	return me.solid


## Whether this body is the thing as it is drawn here: a bar with a shelf behind it and a place for who serves is no counter.
func _suits(what: String) -> bool:
	if what == "" or boxes.is_empty() and not has(what):
		return false
	if boxes.is_empty():
		return true
	if what == "hearth":
		return high <= 10.0 and maxf(w, deep) <= 20.0
	if what == "counter":
		return minf(w, deep) <= 16.0
	if what == "bed":
		return minf(w, deep) >= 8.0 and maxf(w, deep) >= 18.0 and flat <= 14.0 and high <= 22.0
	if what in ["barrel", "crate", "basket"]:
		return maxf(w, deep) <= minf(w, deep) * 1.6
	if what == "barrels":
		return high <= 16.0
	if what == "seat":
		return high <= 12.0 and maxf(w, deep) <= 14.0
	if what == "candle":
		return maxf(w, deep) <= 10.0
	if what == "chest":
		return high <= 14.0
	if what == "shelf":
		return high >= 20.0 and deep <= 9.0
	return true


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
	if int(s["step"]) == 2:                                       # a rich one stands on turned feet, in a carved frame
		var hw := w * 0.5 - 0.1
		var hd := deep * 0.5 - 0.2
		var m := _p(w * 0.5, deep * 0.5, 0.0)
		for a9: float in [-1.0, 1.0]:
			for b9: float in [-1.0, 1.0]:
				k.turned(String(s["dark"]), m + u * a9 * (hw - 0.9) + d * b9 * (hd - 0.9), U, [Vector2(0.7, 0.0), Vector2(1.15, 0.5), Vector2(0.7, 1.3)], 8)
			k.bar(String(s["dark"]), m + d * a9 * (hd - 0.3) - u * hw + U * 1.7, m + d * a9 * (hd - 0.3) + u * hw + U * 1.7, U, 0.5, 0.5, {"segs": 2})
			k.bar(String(s["dark"]), m + u * a9 * (hw - 0.3) - d * hd + U * 1.7, m + u * a9 * (hw - 0.3) + d * hd + U * 1.7, U, 0.5, 0.5)
			k.turned(String(s["dark"]), m + d * (hd - 0.5) + u * a9 * (hw - 0.6) + U * 2.1, U, [Vector2(0.45, 0.0), Vector2(0.62, 0.6), Vector2(0.4, 1.2), Vector2(0.62, (high - 4.4) * 0.5), Vector2(0.4, high - 5.6), Vector2(0.62, high - 5.0), Vector2(0.5, high - 4.4)], 8)
		_motif(m + d * (hd + 0.15) + U * 2.9, u, U, d, w * 0.72, 1.3, _metal())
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
	var rest := maxf(flat - 2.3, 2.4) if not boxes.is_empty() else clampf(high * 0.62, 3.6, 7.0)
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
			var was_o := o
			var lift := maxf(rest - 2.3, 0.0)                         # as high as its body: on short legs
			if lift > 0.3:
				for e9: float in [0.9, long - 0.9]:
					for side9: float in [0.9, wide - 0.9]:
						k.rod(wood, [o + a * e9 + b * side9, o + a * e9 + b * side9 + U * (lift + 1.0)], 0.6, 6)
			o += U * lift
			c += U * lift
			for i in 5:
				k.rod(wood, [o + a * (0.6 + (long - 1.2) * float(i) / 4.0) + U * 1.0 + b * 0.2, o + a * (0.6 + (long - 1.2) * float(i) / 4.0) + U * 1.0 + b * (wide - 0.2)], 0.55, 6)
			for side2: float in [0.6, wide - 0.6]:
				k.rod(wood, [o + b * side2 + U * 2.0, o + b * side2 + a * long + U * 2.0], 0.6, 6)
			var slat := maxi(6, roundi(long / 1.3))
			for i2 in slat:
				k.bar("husk", o + a * (long * (float(i2) + 0.5) / float(slat)) + b * 0.5 + U * 2.7, o + a * (long * (float(i2) + 0.5) / float(slat)) + b * (wide - 0.5) + U * 2.7, U, long / float(slat) * 0.48, 0.3, {"t": k.rnd()})
			k.turned(String(s["cloth2"]), c + a * 3.0 - b * wide * 0.36 + U * 4.0, b, [Vector2(0.0, 0.0), Vector2(1.1, 0.2), Vector2(1.25, wide * 0.36), Vector2(1.1, wide * 0.72 - 0.2), Vector2(0.0, wide * 0.72)], 9)
			h._spread(String(s["cloth"]), o + a * (long * 0.4) + U * 4.1, a, b, long * 0.56, wide, 1.5, k.rnd() * 9.0, 1.0, String(s["cloth2"]))
			o = was_o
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
		"straw":                                                   # as the poor lie: straw heaped between three rough boards, sacking over it
			for side6: float in [0.5, wide - 0.5]:
				k.bar(wood, o + b * side6 + U * rest * 0.36 + a * 0.3, o + b * side6 + U * rest * 0.36 + a * (long - 0.3), b, rest * 0.34, 0.4, {"segs": 4, "strips": 2, "wob": 0.16})
				for e6: float in [1.4, long - 1.4]:
					k.rod("bark", [o + b * side6 + a * e6, o + b * side6 + a * e6 + U * (rest * 0.9)], 0.5, 6)
			k.bar(wood, o + a * (long - 0.5) + U * rest * 0.34, o + a * (long - 0.5) + b * wide + U * rest * 0.34, a, rest * 0.32, 0.4)
			h._lump("straw", c + a * long * 0.5 + U * (rest * 0.55), _half(wide * 0.5 - 0.5, rest * 0.5 + 0.6, long * 0.5 - 0.5) if along else _half(long * 0.5 - 0.5, rest * 0.5 + 0.6, wide * 0.5 - 0.5), 0.3, 0.0, 0.92, 5, 20)
			for i8 in 26:                                            # ends that stick out
				var q8 := c + a * k.between(0.8, long - 0.8) + b * k.between(-0.5, 0.5) * wide * 0.92 + U * (rest + k.between(-0.2, 0.7))
				var w8 := (a * k.between(-1.0, 1.0) + b * k.between(-1.0, 1.0) + U * k.between(-0.1, 0.35)).normalized()
				k.rod("straw", [q8, q8 + w8 * k.between(1.4, 2.8)], 0.11, 3, k.between(0.8, 1.15))
			h._lump("sacking", c + a * 3.2 + U * (rest + 1.1), _half(wide * 0.3, 0.9, 1.9) if along else _half(1.9, 0.9, wide * 0.3), 0.6, k.between(-0.2, 0.2), 1.0, 4, 10)
			h._spread("sacking" if k.rnd() > 0.5 else "russet", o + a * (long * 0.42) + b * 0.8 + U * (rest + 1.5), a, b, long * 0.5, wide - 1.6, 1.0, k.rnd() * 9.0, 0.95)
			return
		_:                                                         # "hides": a broad low box, furs over it
			rest = minf(rest, 9.0)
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
			if t > 0.55:                                             # open, and what is in it
				k.hoop("stave", c + U * (tall - 0.1), U, r * 0.84, 0.34, 16)
				_in_barrel(c + U * (tall - 0.25), r * 0.76, int(t * 1000.0) % 4)
			elif t > 0.28:
				k.rod("table", [c + U * (tall - 0.1) - u * r * 0.5, c + U * (tall + 0.2) + u * r * 0.9 + d * 0.6], 0.25, 5)
				k.turned("table", c + U * (tall - 0.3) - u * r * 0.55, U, [Vector2(0.9, 0.0), Vector2(1.1, 1.0), Vector2(0.9, 1.0), Vector2(0.0, 0.3)], 8)
			else:                                                    # a lid of three boards, a batten over them to lift it by
				for l in 3:
					var j := (float(l) - 1.0) * r * 0.5
					var half := sqrt(maxf(r * r * 0.66 - j * j, 1.0))
					k.bar("table", c + U * (tall - 0.05) + d * j - u * half, c + U * (tall - 0.05) + d * j + u * half, U, r * 0.24, 0.26, {"strips": 2})
				k.bar("beam", c + U * (tall + 0.35) - d * r * 0.66, c + U * (tall + 0.35) + d * r * 0.66, U, 0.55, 0.28)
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


## Flour with its scoop, apples, salted fish or water, in an open barrel; `c` under its rim.
func _in_barrel(c: Vector3, r: float, what: int) -> void:
	if what == 0:
		h._lump("linen", c + U * 0.1, Vector3(r, 0.7, r), 0.9, 0.0, 1.0, 4, 12)
		k.turned("table", c + U * 0.5 + u * r * 0.2, (u + U * 0.5).normalized(), [Vector2(0.0, 0.0), Vector2(0.7, 0.2), Vector2(0.75, 1.6), Vector2(0.2, 1.7), Vector2(0.16, 3.4), Vector2(0.0, 3.4)], 7)
	elif what == 1:
		for i in 15:
			var an := 2.4 * float(i)
			var q := c + Vector3(cos(an), 0, sin(an)) * r * 0.82 * sqrt(float(i) / 15.0) + U * (0.35 - 0.02 * float(i))
			k.turned("apple", q, U, [Vector2(0.0, 0.0), Vector2(0.85, 0.35), Vector2(0.95, 0.95), Vector2(0.5, 1.5), Vector2(0.0, 1.4)], 7)
	elif what == 2:
		h._lump("chalk", c, Vector3(r, 0.35, r), 0.9, 0.0, 0.95, 3, 12)
		for i2 in 6:
			var way := Vector3(cos(2.1 * i2), 0, sin(2.1 * i2))
			k.turned("scale" if i2 % 2 == 0 else "tin", c - way * r * 0.5 + U * (0.5 + 0.22 * i2), way, [Vector2(0.0, 0.0), Vector2(0.5, 0.7), Vector2(0.62, 1.7), Vector2(0.24, 3.4), Vector2(0.62, 4.1), Vector2(0.0, 4.1)], 6)
	else:
		k.turned("water", c - U * 0.5, U, [Vector2(r, 0.0), Vector2(r, 0.12), Vector2(0.0, 0.12)], 16, 0.01)


func _barrels() -> void:
	var n_of := maxi(1, roundi(w / maxf(deep, 1.0)))
	var r := minf(w / float(n_of), deep) * 0.5
	for i in n_of:
		var f := k.between(0.82, 1.0)
		_vessel(_p(w * (float(i) + 0.5) / float(n_of), deep * 0.5, 0.0), r * lerpf(f, 1.0, 0.5), high * f, k.rnd())


## The fire of the house. Nowhere does it lie on bare boards: stone, clay or sand is under it.
func _hearth() -> void:
	var c := _p(w * 0.5, deep * 0.5, 0.0)
	var r := minf(w, deep) * 0.5
	var form := String(s["hearth"])
	var step := int(s["step"])
	match form:
		"stones":                                                  # field stones round it on a bed of sand; three legs and a pot
			k.turned("sand", c, U, [Vector2(r + 1.6, 0.0), Vector2(r + 1.2, 0.35), Vector2(0.0, 0.45)], 18, 0.03)
			for i in 13:
				var an := TAU * float(i) / 13.0 + k.between(-0.08, 0.08)
				h._lump("stone", c + Vector3(cos(an), 0, sin(an)) * (r - 0.9) + U * 0.7, Vector3(k.between(1.0, 1.5), k.between(0.9, 1.5), k.between(0.9, 1.3)), 0.7, -an, k.between(0.75, 1.0), 4, 7)
			_fire(c + U * 0.5, r * 0.68)
			_legs_over(c, r * 0.9, 13.0)
			_pot(c + U * 5.0, "wrought", 1.0)  # theme-lint: ok (a stuff to draw in)
		"crane":                                                   # a raised hearth of cut stone, an iron arm that swings the kettle over it, a spit before it
			_solid_to(c, r, 7.0)
			for f: Array in [[u, d], [-u, d], [d, u], [-d, u]]:
				k.masonry("stone" if step < 2 else "brick", c + (f[0] as Vector3) * (r - 0.5), f[1], U, f[0], -r + 0.3, 0.0, r - 0.3, 4.4, 2.2)
			k.bar("stone", c - u * (r + 0.2) + U * 4.8, c + u * (r + 0.2) + U * 4.8, U, r + 0.2, 0.5, {"segs": 3, "strips": 3, "edge": 0.35})
			_fire(c + U * 5.3, r * 0.5)
			var post := c - d * (r - 0.9) + u * (r - 0.9)
			k.rod("wrought", [post + U * 5.0, post + U * 15.0], 0.34, 6)  # theme-lint: ok (a stuff to draw in)
			k.rod("wrought", [post + U * 14.4, c + U * 14.8], 0.26, 5)  # theme-lint: ok (a stuff to draw in)
			k.rod("wrought", [post + U * 11.4, post.lerp(c, 0.55) + U * 14.5], 0.18, 5)  # theme-lint: ok (a stuff to draw in)
			k.rod("wrought", [c + U * 14.8, c + U * 13.2], 0.13, 4)  # theme-lint: ok (a stuff to draw in)
			_kettle(c + U * 9.6, "copper" if step == 2 else "wrought")  # theme-lint: ok (a stuff to draw in)
			if step > 0:
				for e: float in [-1.0, 1.0]:
					k.rod("wrought", [c + u * e * (r - 0.8) + d * (r - 1.6) + U * 5.2, c + u * e * (r - 0.8) + d * (r - 1.6) + U * 8.0], 0.2, 4)  # theme-lint: ok (a stuff to draw in)
				k.rod("wrought", [c - u * r + d * (r - 1.6) + U * 8.0, c + u * r + d * (r - 1.6) + U * 8.0], 0.16, 4)  # theme-lint: ok (a stuff to draw in)
				h._lump("crust", c + d * (r - 1.6) + U * 8.0, _half(2.0, 1.0, 1.0), 0.8, 0.0, 0.9, 5, 9)
		"long":                                                    # the long fire: a trough of slabs set on edge, stones to cook on, soapstone bowls by it
			var l := r + 2.3
			var t := r * 0.72
			k.bar("clay", c - u * (l - 0.4) + U * 0.3, c + u * (l - 0.4) + U * 0.3, U, t, 0.3, {"segs": 3, "strips": 2})
			for a: float in [-1.0, 1.0]:
				for g in 3:
					k.bar("stone", c + d * a * t + u * l * (float(g) * 2.0 / 3.0 - 1.0) + U * 1.3, c + d * a * t + u * (l * (float(g + 1) * 2.0 / 3.0 - 1.0) - 0.15) + U * (1.3 + k.between(-0.2, 0.2)), d, 1.3, 0.5, {"edge": 0.3, "strips": 2})
				k.bar("stone", c + u * a * l - d * t + U * 1.2, c + u * a * l + d * t + U * 1.2, u, 1.2, 0.5, {"edge": 0.3})
			_fire(c - u * l * 0.34 + U * 0.6, t * 0.72)
			_fire(c + u * l * 0.34 + U * 0.6, t * 0.72)
			k.bar("slate", c - d * (t + 0.3) + U * 3.0, c + d * (t + 0.3) + U * 3.0, U, 1.9, 0.35, {"edge": 0.25})      # a baking stone across it
			for b: float in [-0.5, 0.5]:
				h._lump("crust", c + d * b * t + U * 3.6, Vector3(1.3, 0.35, 1.3), 0.9, 0.0, 1.0, 3, 9)
			_bowl_of(c + u * (l - 0.8) + d * (t - 0.4) + U * 2.5, "slate", 1.3)
			if step == 2:                                              # a chain from the roof, and the great cauldron
				_chain(c + U * 9.6, 17.0)
				_pot(c + U * 5.2, "bell", 1.05)
		"peat":                                                    # turves that glow in a kerb of slabs; the pot hangs on its chain from the roof
			k.bar("clay", c - u * r * 0.9 + U * 0.25, c + u * r * 0.9 + U * 0.25, U, r * 0.9, 0.25)
			for i2 in 4:
				var way := [u, d, -u, -d][i2] as Vector3
				var side := [d, u, d, u][i2] as Vector3
				k.bar("stone", c + way * (r - 0.9) - side * r + U * 0.9, c + way * (r - 0.9) + side * r + U * 0.9, way, 1.2, 0.8, {"segs": 3, "edge": 0.3, "wob": 0.1})
			for i3 in 7:                                              # the turves lean together
				var an3 := TAU * float(i3) / 7.0
				var out3 := Vector3(cos(an3), 0, sin(an3))
				k.bar("bark", c + out3 * r * 0.55 + U * 0.6, c + out3 * r * 0.12 + U * 3.0, out3, 0.8, 0.5, {"edge": 0.25})
			_coals(c + U * 0.6, r * 0.6, 14)
			k.burn(c + U * 2.6, 1.3)
			_chain(c + U * 9.4, 16.0)
			_pot(c + U * 5.0, "wrought", 1.0)  # theme-lint: ok (a stuff to draw in)
		"clay":                                                    # a hearth of river clay with its own three horns, an earthen pot on them
			k.turned("clay", c, U, [Vector2(r, 0.0), Vector2(r * 0.96, 1.8), Vector2(r * 0.8, 2.4), Vector2(r * 0.7, 1.4), Vector2(0.0, 0.7)], 18, 0.05)
			_fire(c + U * 0.7, r * 0.6)
			for i4 in 3:
				var an4 := TAU * (float(i4) + 0.3) / 3.0
				k.turned("clay", c + Vector3(cos(an4), 0, sin(an4)) * r * 0.6 + U * 0.8, U - Vector3(cos(an4), 0, sin(an4)) * 0.25, [Vector2(1.0, 0.0), Vector2(0.7, 2.4), Vector2(0.9, 3.2), Vector2(0.0, 3.5)], 8)
			k.turned("char", c + U * 4.0, U, [Vector2(0.8, 0.0), Vector2(2.3, 1.1), Vector2(2.7, 2.4), Vector2(1.9, 3.7), Vector2(2.3, 4.3), Vector2(1.8, 4.3), Vector2(1.5, 3.5), Vector2(0.0, 3.3)], 13, 0.03)
			k.rod("willow", [c + U * 7.0, c + U * 11.5 + u * 1.6], 0.2, 5)
		"tannur":                                                  # a clay cylinder one bakes in: flat loaves on its wall, the fire at its foot
			_solid_to(c, r, 12.0)
			k.turned("sand", c, U, [Vector2(r + 1.4, 0.0), Vector2(r + 1.0, 0.35), Vector2(0.0, 0.45)], 18, 0.03)
			k.turned("clay", c, U, [Vector2(r * 0.98, 0.0), Vector2(r, 3.0), Vector2(r * 0.86, 9.0), Vector2(r * 0.66, 12.0), Vector2(r * 0.52, 12.0), Vector2(r * 0.6, 9.0), Vector2(r * 0.6, 5.0), Vector2(0.0, 5.0)], 18, 0.04)
			for y: float in [4.2, 8.4]:
				k.hoop("clay", c + U * y, U, r * (1.0 if y < 5.0 else 0.88), 0.34, 18, 0.9)
			_coals(c + U * 5.0, r * 0.5, 12)
			k.burn(c + U * 7.0, 2.6)
			k.turned("coal", c + d * (r * 0.93) + U * 0.9, d, [Vector2(1.2, 0.0), Vector2(1.2, 0.25), Vector2(0.0, 0.25)], 8, 0.1, -1.0, 1.0, true)
			for i5 in 2 + step:
				k.turned("crust", c + u * (r + 0.2 - 3.4) + d * (1.5 * i5 - 1.5) + U * (12.1 + 0.3 * i5), U, [Vector2(1.9, 0.0), Vector2(1.9, 0.3), Vector2(0.0, 0.42)], 10)
		"ring":                                                    # an iron ring on feet, the wide cauldron of a whole camp in it, felt and dung cakes by
			k.turned("sand", c, U, [Vector2(r + 1.2, 0.0), Vector2(r + 0.8, 0.3), Vector2(0.0, 0.4)], 18, 0.03)
			_fire(c + U * 0.4, r * 0.6)
			for i6 in 4:
				var an6 := TAU * (float(i6) + 0.5) / 4.0
				var out6 := Vector3(cos(an6), 0, sin(an6))
				k.rod("wrought", [c + out6 * r * 0.98, c + out6 * r * 0.72 + U * 2.4, c + out6 * r * 0.8 + U * 5.0], 0.34, 5)  # theme-lint: ok (a stuff to draw in)
			for y2: float in [2.2, 5.0]:
				k.hoop("wrought", c + U * y2, U, r * (0.72 if y2 < 3.0 else 0.8), 0.28, 16)  # theme-lint: ok (a stuff to draw in)
			var metal := "wrought" if step == 0 else ("copper" if step == 1 else "bell")  # theme-lint: ok (a stuff to draw in)
			k.turned(metal, c + U * 3.4, U, [Vector2(r * 0.3, 0.0), Vector2(r * 0.66, 0.9), Vector2(r * 0.84, 2.6), Vector2(r * 0.95, 3.0), Vector2(r * 0.95, 3.4), Vector2(r * 0.76, 3.1), Vector2(0.0, 2.7)], 18, 0.03)
			h._lump("russet", c + U * 6.1, Vector3(r * 0.66, 0.35, r * 0.66), 0.9, 0.0, 0.9, 3, 12)
			k.rod("table", [c + U * 6.0 - u * 1.0, c + U * 10.0 + u * 2.6], 0.24, 5)
		"tray":                                                    # a tray of sand in a frame of poles: fire in a house of boards
			for a2: float in [-1.0, 1.0]:
				for b2: float in [-1.0, 1.0]:
					k.rod(String(s["wood"]), [c + u * a2 * (r - 0.6) + d * b2 * (r - 0.6), c + u * a2 * (r - 0.6) + d * b2 * (r - 0.6) + U * 4.6], 0.5, 6)
				k.rod(String(s["wood"]), [c + u * a2 * (r - 0.6) - d * (r + 0.4) + U * 2.6, c + u * a2 * (r - 0.6) + d * (r + 0.4) + U * 2.6], 0.5, 6)
				k.rod(String(s["wood"]), [c + d * a2 * (r - 0.6) - u * (r + 0.4) + U * 3.2, c + d * a2 * (r - 0.6) + u * (r + 0.4) + U * 3.2], 0.5, 6)
			h._lump("sand", c + U * 3.0, _half(r - 0.8, 0.9, r - 0.8), 0.3, 0.0, 1.0, 4, 16)
			_fire(c + U * 3.7, r * 0.5)
			for i7 in 3:                                              # green sticks bent over it, leaves with fish in them on top
				k.rod("willow", [c - u * (r - 1.0) + d * (float(i7) - 1.0) * 2.0 + U * 3.6, c - u * 1.8 + d * (float(i7) - 1.0) * 2.0 + U * 8.2, c + u * 1.8 + d * (float(i7) - 1.0) * 2.0 + U * 8.2, c + u * (r - 1.0) + d * (float(i7) - 1.0) * 2.0 + U * 3.6], 0.22, 4)
			for i8 in 2 + step:
				h._lump("herb", c + u * (1.5 * float(i8) - 1.5) + U * 8.7, Vector3(0.7, 0.45, 2.0), 0.9, 0.3 * float(i8), 1.1, 3, 8)
		"oven":                                                    # a round oven of clay and brick, its mouth to the room, what is done on its shelf
			_solid_to(c, r, 12.0)
			for f2: Array in [[u, d], [-u, d], [d, u], [-d, u]]:
				k.masonry("brick" if step > 0 else "stone", c + (f2[0] as Vector3) * (r - 0.5), f2[1], U, f2[0], -r + 0.3, 0.0, r - 0.3, 3.6, 1.8)
			k.bar("stone", c - u * r + U * 4.0, c + u * r + U * 4.0, U, r, 0.45, {"strips": 3, "edge": 0.3})
			h._lump("clay", c - d * 0.7 + U * 7.6, Vector3(r * 0.9, 5.2, r * 0.9) if step < 2 else Vector3(r * 0.92, 5.6, r * 0.92), 0.85, 0.0, 1.0, 8, 18)
			for i9 in 7:                                              # the arch of its mouth
				var an9 := PI * float(i9) / 6.0
				k.bar("brick", c + d * (r * 0.72) + u * cos(an9) * 2.5 + U * (5.0 + sin(an9) * 3.1), c + d * (r * 0.98) + u * cos(an9) * 2.5 + U * (5.0 + sin(an9) * 3.1), (u * cos(an9) + U * sin(an9)).normalized(), 0.7, 0.55, {"edge": 0.2})
			k.turned("char", c + d * (r * 0.74) + U * 6.0, d, [Vector2(2.1, 0.0), Vector2(2.1, 0.12), Vector2(0.0, 0.12)], 12)
			_coals(c + d * (r * 0.82) + U * 4.7, 1.5, 8)
			k.burn(c + d * (r * 0.84) + U * 5.0, 1.7)
			k.turned("clay", c - d * 0.7 + U * 12.2, U, [Vector2(1.3, 0.0), Vector2(1.0, 2.2), Vector2(1.3, 2.6), Vector2(0.0, 2.6)], 10)
		"tiled":                                                   # a stove of glazed tiles, warm all night; the fire shows through its iron door
			var up := 21.0 + 3.0 * float(step)
			_solid_to(c, r, up)
			var tile := "glaze" if step > 0 else "clay"
			k.bar("stone", c, c + U * 2.4, u, r, r, {"edge": 0.3, "strips": 2})
			for part: Array in [[2.4, up * 0.56, r * 0.92], [up * 0.62, up - 1.4, r * 0.76]]:
				var hw := float(part[2])
				for f3: Array in [[u, d], [-u, d], [d, u], [-d, u]]:
					var cols := 3
					var rows := maxi(2, roundi((float(part[1]) - float(part[0])) / (hw * 2.0 / 3.0)))
					for cx in cols:
						for cy in rows:
							k.block(tile, c + (f3[0] as Vector3) * (hw - 0.3), f3[1], U, f3[0], lerpf(-hw, hw, float(cx) / 3.0) + 0.06, lerpf(float(part[0]), float(part[1]), float(cy) / float(rows)) + 0.06,
								lerpf(-hw, hw, float(cx + 1) / 3.0) - 0.06, lerpf(float(part[0]), float(part[1]), float(cy + 1) / float(rows)) - 0.06, 0.3, 0.4, k.rnd(), k.between(0.9, 1.1))
			k.bar(tile, c - u * r * 0.98 + U * up * 0.59, c + u * r * 0.98 + U * up * 0.59, U, r * 0.98, up * 0.03, {"edge": 0.3, "gain": 0.85})
			k.bar(tile, c - u * r * 0.86 + U * (up - 0.9), c + u * r * 0.86 + U * (up - 0.9), U, r * 0.86, 0.7, {"edge": 0.35, "gain": 0.85})
			k.block("wrought", c + d * (r * 0.92 - 0.1), u, U, d, -2.0, 4.0, 2.0, 8.6, 0.35, 0.25, 0.4)  # theme-lint: ok (a stuff to draw in)
			for g2 in 4:
				k.turned("coal", c + d * (r * 0.92 + 0.3) + u * (float(g2) * 0.9 - 1.35) + U * 5.0, U, [Vector2(0.2, 0.0), Vector2(0.2, 2.4), Vector2(0.0, 2.4)], 4, 0.1, -1.0, 1.0, true)
			_motif(c + d * (r * 0.76 + 0.2) + U * up * 0.8, u, U, d, r * 1.3, 2.4, _metal())
			_kettle(c + U * (up * 0.62 + 0.0) + d * (r * 0.84), "copper")
		_:                                                         # "brazier": a bowl of fire on feet
			var metal2 := _metal() if _metal() != "cord" else "wrought"  # theme-lint: ok (a stuff to draw in)
			k.turned("stone", c, U, [Vector2(r * 1.05, 0.0), Vector2(r * 1.02, 0.5), Vector2(0.0, 0.5)], 18, 0.02)
			k.turned(metal2, c + U * 3.2, U, [Vector2(r * 0.3, 0.0), Vector2(r * 0.72, 0.9), Vector2(r * 0.84, 2.2), Vector2(r * 0.74, 2.2), Vector2(r * 0.6, 1.2), Vector2(0.0, 0.8)], 16, 0.03)
			for i10 in 3:
				var an10 := TAU * float(i10) / 3.0 + 0.5
				var out10 := Vector3(cos(an10), 0, sin(an10))
				k.rod(metal2, [c + out10 * r * 0.9 + U * 0.5, c + out10 * r * 0.55 + U * 1.8, c + out10 * r * 0.72 + U * 4.2], 0.35, 5)
			k.hoop(metal2, c + U * 1.5, U, r * 0.58, 0.2, 14)
			if step == 2:
				for i11 in 8:
					var an11 := TAU * float(i11) / 8.0
					k.turned(metal2, c + Vector3(cos(an11), 0, sin(an11)) * r * 0.8 + U * 5.3, U, [Vector2(0.28, 0.0), Vector2(0.4, 0.5), Vector2(0.0, 1.3)], 6)
			_fire(c + U * 4.6, r * 0.56)


## It stands higher than its body: a player is stopped by it.
func _solid_to(c: Vector3, r: float, up: float) -> void:
	solid.append(AABB(c - Vector3(r, 0, r) * 0.94, Vector3(r * 1.88, up, r * 1.88)))


func _coals(c: Vector3, r: float, n_of: int) -> void:
	h._lump("ash", c + U * 0.1, Vector3(r, 0.5, r), 0.9, 0.0, 0.8, 3, 12)
	for i in n_of:
		var an := k.between(0.0, TAU)
		k.turned("coal", c + Vector3(cos(an), 0, sin(an)) * r * k.between(0.1, 0.85) + U * 0.5, U, [Vector2(0.6, 0.0), Vector2(0.4, 0.5), Vector2(0.0, 0.6)], 5, 0.2, -1.0, 1.0, true)


func _fire(c: Vector3, r: float) -> void:
	_coals(c, r, 9)
	for i in 4:
		var an := TAU * (float(i) + k.between(0.0, 0.5)) / 4.0
		var out := Vector3(cos(an), 0, sin(an))
		k.rod("char" if i % 2 == 0 else "bark", [c + out * r * 0.95 + U * 0.5, c - out * r * 0.12 + U * 2.1], 0.62, 6, 0.9)
	for i2 in 3:
		k.burn(c + Vector3(k.between(-1, 1), 0, k.between(-1, 1)) * r * 0.35 + U * 1.2, k.between(1.9, 3.0))


func _legs_over(c: Vector3, r: float, up: float) -> void:
	for i in 3:
		var an := TAU * float(i) / 3.0 + 0.2
		k.rod("wrought", [c + Vector3(cos(an), 0, sin(an)) * r, c + U * up], 0.28, 5)  # theme-lint: ok (a stuff to draw in)
	k.rod("wrought", [c + U * up, c + U * (up - 3.4)], 0.14, 4)  # theme-lint: ok (a stuff to draw in)


## Links up into the dark under the roof.
func _chain(from: Vector3, long: float) -> void:
	for i in int(long / 1.1):
		k.hoop("wrought", from + U * (1.1 * float(i) + 0.5), u if i % 2 == 0 else d, 0.5, 0.13, 6)  # theme-lint: ok (a stuff to draw in)


func _pot(c: Vector3, role: String, big: float) -> void:
	k.turned(role, c, U, [Vector2(1.0, 0.0) * big, Vector2(2.3, 0.9) * big, Vector2(2.6, 2.4) * big, Vector2(2.1, 3.7) * big, Vector2(2.4, 4.1) * big, Vector2(1.9, 4.1) * big, Vector2(1.7, 3.3) * big, Vector2(0.0, 3.1) * big], 12, 0.02)
	h._lump(["russet", "moss", "weld"][int(k.rnd() * 2.99)], c + U * 3.3 * big, Vector3(1.6, 0.3, 1.6) * big, 0.9, 0.0, 0.9, 3, 9)
	k.rod(role, [c + U * 4.0 * big - u * 2.3 * big, c + U * 4.8 * big, c + U * 4.0 * big + u * 2.3 * big], 0.16, 4)


func _kettle(c: Vector3, role: String) -> void:
	k.turned(role, c, U, [Vector2(1.3, 0.0), Vector2(1.9, 0.6), Vector2(1.8, 1.6), Vector2(1.0, 2.4), Vector2(0.5, 2.6), Vector2(0.3, 3.0), Vector2(0.0, 3.1)], 12, 0.02)
	k.rod(role, [c + u * 1.6 + U * 0.9, c + u * 2.6 + U * 2.0], 0.28, 5)
	k.rod(role, [c - u * 1.4 + U * 2.0, c + U * 3.8, c + u * 1.4 + U * 2.0], 0.14, 4)


func _bowl_of(c: Vector3, role: String, r: float) -> void:
	k.turned(role, c, U, [Vector2(r * 0.5, 0.0), Vector2(r, 0.8), Vector2(r * 0.84, 0.85), Vector2(0.0, 0.35)], 10)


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


## A table: its board at the height its body has, on trestles, legs or a chest of boards; what its builder laid on it lies on it.
func _table() -> void:
	var wood := String(s["wood"])
	var dark := String(s["dark"])
	var j0 := 0.0
	var j1 := deep
	if deep >= 26.0 and w >= 20.0:                                # its two benches are part of it, one on each side
		for j: float in [3.0, deep - 2.5]:
			_sit_on(_p(w * 0.5, j, 0.0), u, d, w * 0.5 - 0.8, 2.0, 7.0)
		j0 = 9.0
		j1 = deep - 8.0
	var top := flat if flat >= 6.0 else high
	if top < 12.0 and deep >= 26.0:
		top = 12.0
	var c := _p(w * 0.5, (j0 + j1) * 0.5, 0.0)
	var hw := w * 0.5
	var hj := (j1 - j0) * 0.5
	var boards := maxi(3, roundi(hj * 2.0 / 3.2))
	for i in boards:
		var j2 := lerpf(-hj, hj, (float(i) + 0.5) / float(boards))
		k.bar(wood, c - u * hw + d * j2 + U * (top - 0.55), c + u * hw + d * j2 + U * (top - 0.55), U, hj / float(boards) - 0.04, 0.55, {"segs": 3, "strips": 2, "edge": 0.25, "wob": 0.06})
	var form := posmod(hash([s["seed"], "table"]), 3)
	for a: float in [-1.0, 1.0]:
		var e := c + u * a * (hw - 2.4)
		if form == 0:                                              # crossed legs, a rail through them
			for b: float in [-1.0, 1.0]:
				k.bar(dark, e - d * b * (hj - 1.0), e + d * b * (hj - 1.4) + U * (top - 1.1), u, 0.8, 0.5, {"segs": 2})
		elif form == 1:                                            # turned legs
			for b2: float in [-1.0, 1.0]:
				k.turned(wood, e + d * b2 * (hj - 1.4), U, [Vector2(0.6, 0.0), Vector2(0.9, 0.7), Vector2(0.55, 1.6), Vector2(0.95, top * 0.45), Vector2(0.6, top * 0.6), Vector2(0.9, top - 1.1)], 8)
		else:                                                      # a board at each end, cut out below
			k.bar(wood, e + U * 2.0, e + U * (top - 1.1), u, hj * 0.62, 0.55, {"strips": 3})
			k.bar(dark, e - d * (hj - 0.6) + U * 0.8, e + d * (hj - 0.6) + U * 0.8, U, 0.9, 0.8)
	k.bar(dark, c - u * (hw - 2.4) + U * top * (0.5 if form == 0 else 0.3), c + u * (hw - 2.4) + U * top * (0.5 if form == 0 else 0.3), U, 0.55, 0.6, {"segs": 2})
	if boxes.is_empty() or deep >= 26.0:
		_supper(c + U * top, hw - 3.0, hj - 1.6)
	else:
		_rest(top)


## What is left on a table: a jug, bowls, a loaf, a light; by the house's seed and its means.
func _supper(c: Vector3, hi: float, hj: float) -> void:
	var what: Array[String] = ["jug", "bowl", "loaf", "mug", "bowl", "candle", "apples", "cloth"]
	for i in 2 + int(s["step"]) + int(k.rnd() * 2.0):
		var q := c + u * (lerpf(-hi, hi, (float(i) + k.between(0.2, 0.8)) / float(3 + int(s["step"])))) + d * k.between(-hj, hj) * 0.7
		match what[int(k.rnd() * 7.99)]:
			"jug": k.turned("clay", q, U, [Vector2(0.9, 0.0), Vector2(1.45, 1.2), Vector2(0.8, 2.9), Vector2(1.0, 3.5), Vector2(0.0, 3.1)], 9)
			"bowl":
				k.turned("table" if int(s["step"]) < 2 else "plate", q, U, [Vector2(0.7, 0.0), Vector2(1.6, 0.9), Vector2(1.4, 0.95), Vector2(0.5, 0.4), Vector2(0.0, 0.4)], 10)
				k.rod("table", [q + U * 0.9 - u * 0.5, q + U * 1.3 + u * 1.9], 0.14, 4)
			"loaf": h._lump("crust", q + U * 0.9, Vector3(1.9, 1.0, 1.3), 0.85, k.rnd() * 3.0, 1.0, 5, 10)
			"mug": k.mug(q, "stave", k.rnd() * 6.0)
			"candle": k.candle(q, 2.0)
			"apples":
				for a in 3:
					k.turned("apple", q + Vector3(cos(a * 2.1), 0, sin(a * 2.1)) * 0.9, U, [Vector2(0.0, 0.0), Vector2(0.85, 0.35), Vector2(0.95, 0.95), Vector2(0.5, 1.5), Vector2(0.0, 1.4)], 7)
			_: k.bar(String(s["cloth"]), q - u * 2.4 + U * 0.08, q + u * 2.4 + U * 0.08, U, 1.8, 0.08, {"strips": 4})


## Something to sit on: middle `c` on the floor, along `a`, half `long` by half `wide`, `up` high.
func _sit_on(c: Vector3, a: Vector3, b: Vector3, long: float, wide: float, up: float) -> void:
	var wood := String(s["wood"])
	k.bar(wood, c - a * long + U * (up - 0.5), c + a * long + U * (up - 0.5), U, wide, 0.5, {"segs": 3, "strips": 4, "edge": 0.3, "wob": 0.1})
	for e: float in [-1.0, 1.0]:
		if posmod(hash([s["seed"], "bench"]), 2) == 0:
			for f: float in [-1.0, 1.0]:
				k.rod(wood, [c + a * e * (long - 1.0) + b * f * wide * 0.85, c + a * e * (long - 2.0) + b * f * wide * 0.4 + U * (up - 0.8)], 0.42, 6)
		else:
			k.bar(wood, c + a * e * (long - 1.6), c + a * e * (long - 1.6) + U * (up - 0.9), a, wide * 0.8, 0.4)


func _bench() -> void:
	var long_u := w >= deep
	var up := minf(flat, 9.0)
	_sit_on(_p(w * 0.5, deep * 0.5, 0.0), u if long_u else d, d if long_u else u, maxf(w, deep) * 0.5, minf(minf(w, deep) * 0.5, 3.6), up)
	if int(s["step"]) == 2 and String(s["motif"]) != "none":
		h._lump(String(s["cloth"]), _p(w * 0.5, deep * 0.5, up + 0.5) + (u if long_u else d) * k.between(-3.0, 3.0), _half(3.2, 0.7, 1.8) if long_u else _half(1.8, 0.7, 3.2), 0.4)
	if high > up + 2.0 and not boxes.is_empty():
		_rest(up)


## Boards on the wall, and what this house keeps on them.
func _shelf() -> void:
	var wood := String(s["wood"])
	for i: float in [0.5, w - 0.5]:
		k.bar(wood, _p(i, deep * 0.5, 0.0), _p(i, deep * 0.5, high), u, deep * 0.5, 0.5, {"strips": 3, "segs": 3})
	var rows := maxi(2, roundi(high / 10.0))
	for r in rows + 1:
		var y := minf(1.5 + 10.0 * float(r), high - 0.5)
		k.bar(wood, _p(0.8, deep * 0.5, y), _p(w - 0.8, deep * 0.5, y), U, deep * 0.5 - 0.1, 0.45, {"strips": 3, "segs": 2})
		if r >= rows:
			continue
		var i2 := 2.4
		while i2 < w - 2.6:
			i2 += _kept_thing(_p(i2, deep * 0.5, y + 0.45)) + k.between(0.3, 1.6)
	if String(s["motif"]) != "none":
		_motif(_p(w * 0.5, deep - 0.1, high - 1.4), u, U, d, w * 0.8, 1.6, String(s["dark"]))


## One thing on a board, standing at `q`; how wide it is.
func _kept_thing(q: Vector3) -> float:
	match int(k.rnd() * 8.99):
		0, 1:
			var r := k.between(1.1, 1.7)
			var t := k.between(2.6, 5.6)
			k.turned("clay" if k.rnd() > 0.4 else "jar", q, U, [Vector2(r * 0.6, 0.0), Vector2(r, t * 0.4), Vector2(r * 0.85, t * 0.72), Vector2(r * 0.5, t * 0.86), Vector2(r * 0.62, t), Vector2(0.0, t * 0.92)], 10)
			return r * 2.0
		2:
			for j in 3:
				k.bar(["linen", String(s["cloth"]), String(s["cloth2"])][j], q - u * 1.6 + U * (0.45 + 0.9 * j), q + u * 1.6 + U * (0.45 + 0.9 * j), U, minf(deep * 0.36, 2.2), 0.42)
			return 3.4
		3:
			k.bottle(q, ["green", "brown", "blue", "amber"][int(k.rnd() * 3.99)], int(k.rnd() * 2.99), 0.9)
			return 2.0
		4:
			for j2 in 1 + int(k.rnd() * 2.99):
				k.turned("table", q + U * 0.75 * j2, U, [Vector2(0.8, 0.0), Vector2(1.8, 0.9), Vector2(1.6, 0.95), Vector2(0.0, 0.4)], 10)
			return 3.6
		5:
			_weave("willow", q + U * 0.0, 1.9, minf(1.7, deep * 0.36), 2.2, true)
			for j3 in 4:
				k.turned("apple" if k.rnd() > 0.5 else "onion", q + Vector3(cos(j3 * 1.6), 0, sin(j3 * 1.6)) * 0.8 + U * 1.6, U, [Vector2(0.0, 0.0), Vector2(0.8, 0.4), Vector2(0.8, 1.0), Vector2(0.0, 1.5)], 6)
			return 4.0
		6:
			if int(s["step"]) == 2:
				for j4 in 4:
					k.bar(["madder", "woad", "russet", "moss"][j4], q + u * (0.5 * j4 - 0.8), q + u * (0.5 * j4 - 0.8) + U * k.between(3.0, 4.2), d, 0.22, 1.4)
				return 2.6
			h._lump("sacking", q + U * 1.3, Vector3(1.5, 1.5, minf(1.5, deep * 0.3)), 0.75, 0.0, 1.0, 5, 10)
			return 3.0
		7:
			h._lump("crust", q + U * 0.9, Vector3(1.8, 1.0, 1.3), 0.85, k.rnd(), 1.0, 5, 10)
			return 3.6
		_:
			return 2.4                                               # a gap: something was taken


func _sacks() -> void:
	var n_of := maxi(1, roundi(maxf(w, deep) / 8.0))
	var long_u := w >= deep
	for i in n_of:
		var f := (float(i) + 0.5) / float(n_of)
		var q := _p(w * f, deep * 0.5, 0.0) if long_u else _p(w * 0.5, deep * f, 0.0)
		var r := minf(maxf(w, deep) / float(n_of), minf(w, deep)) * 0.5
		var tall := high * k.between(0.8, 1.0)
		var open := k.rnd() > 0.55
		h._lump("sacking", q + U * tall * 0.42, Vector3(r * 0.96, tall * 0.43, r * 0.9), 0.62, k.rnd(), k.between(0.9, 1.08), 7, 14)
		if open:                                                      # its mouth rolled back, grain or roots in it
			k.turned("sacking", q + U * tall * 0.7, U, [Vector2(r * 0.7, 0.0), Vector2(r * 0.86, tall * 0.1), Vector2(r * 0.6, tall * 0.2), Vector2(r * 0.5, tall * 0.1)], 12, 0.05)
			h._lump("straw" if k.rnd() > 0.5 else "onion", q + U * tall * 0.8, Vector3(r * 0.55, tall * 0.1, r * 0.55), 0.9, 0.0, 1.0, 3, 9)
		else:
			k.turned("sacking", q + U * tall * 0.78, U, [Vector2(r * 0.5, 0.0), Vector2(r * 0.2, tall * 0.1), Vector2(r * 0.42, tall * 0.22), Vector2(0.0, tall * 0.2)], 9, 0.06)
			k.hoop("cord", q + U * tall * 0.88, U, r * 0.24, 0.16, 8)


func _jars() -> void:
	var n_of := maxi(1, roundi(maxf(w, deep) / maxf(minf(w, deep), 1.0)))
	var was := String(s["barrel"])
	s = s.duplicate()
	s["barrel"] = "jar"
	for i in n_of:
		var f := (float(i) + 0.5) / float(n_of)
		var g := k.between(0.78, 1.0) if n_of > 1 else 1.0
		_vessel(_p(w * f, deep * 0.5, 0.0) if w >= deep else _p(w * 0.5, deep * f, 0.0), minf(w, deep) * 0.5 * lerpf(g, 1.0, 0.5), high * g, k.rnd())
	s["barrel"] = was


func _basket() -> void:
	var c := _p(w * 0.5, deep * 0.5, 0.0)
	_weave("willow" if k.rnd() > 0.35 else "reed", c, w * 0.47, deep * 0.47, high * 0.72)
	_filled(c + U * high * 0.62, w * 0.4, deep * 0.4, k.rnd())


# ------------------------------------------------------------------ what has no drawing of its own

## The boxes its builder set it down in, above `from` (over its foot), each in this people's stuff with worked edges: wood as boards, cloth and straw soft,
## iron drawn, pots turned, what burns burning.
func _rest(from: float) -> void:
	for i in range(0, boxes.size(), 7):
		var lo := Vector3(boxes[i + 1], boxes[i + 2], boxes[i + 3]) + at
		var hi := Vector3(boxes[i + 4] + 1, boxes[i + 5] + 1, boxes[i + 6] + 1) + at
		if lo.y - o.y < from - 0.6:
			continue
		var of: Array = stuff.get(str(boxes[i]), ["?", "808080"])  # theme-lint: ok (none told)
		var role := String(STUFF.get(StringName(String(of[0])), ""))
		if role == "":
			role = "own_" + String(of[1])
			if not k.shades.has(role):
				k.shades[role] = [Color(String(of[1])).srgb_to_linear()] as Array[Color]
				k.kinds[role] = FineCraft.CLOTH
		elif s.has(role):
			role = String(s[role]) if String(s[role]) != "" else "cord"
		_one_box(role, lo, hi)


func _one_box(role: String, lo: Vector3, hi: Vector3) -> void:
	var c := (lo + hi) * 0.5
	var e := (hi - lo) * 0.5
	if role == "lamp":
		k.burn(Vector3(c.x, lo.y, c.z), clampf(e.y * 1.4, 0.8, 2.4))
		return
	if role == "ember":  # theme-lint: ok (a stuff)
		h._lump("ash", Vector3(c.x, lo.y + 0.2, c.z), Vector3(e.x, 0.5, e.z), 0.6, 0.0, 0.8, 3, 12)
		for i in clampi(roundi(e.x * e.z * 0.35), 3, 14):
			k.turned("coal", Vector3(k.between(lo.x, hi.x), lo.y + 0.4, k.between(lo.z, hi.z)), U, [Vector2(0.6, 0.0), Vector2(0.4, 0.5), Vector2(0.0, 0.6)], 5, 0.2, -1.0, 1.0, true)
		k.burn(Vector3(c.x, lo.y + 0.6, c.z), clampf(minf(e.x, e.z) * 0.6, 1.0, 2.6))
		return
	if role == "jar" and maxf(e.x, e.z) <= 4.5 and minf(e.x, e.z) >= 1.0 and e.y >= 1.0:
		var r := minf(e.x, e.z)
		var t := e.y * 2.0
		k.turned("clay" if k.rnd() > 0.5 else "jar", Vector3(c.x, lo.y, c.z), U, [Vector2(r * 0.62, 0.0), Vector2(r, t * 0.42), Vector2(r * 0.84, t * 0.76), Vector2(r * 0.56, t * 0.9), Vector2(r * 0.7, t), Vector2(0.0, t * 0.94)], 10)
		return
	if role in SOFT and minf(e.x, e.z) >= 1.0 and e.y >= 1.0:
		h._lump(role, c, e * 1.04, 0.34, 0.0, k.between(0.92, 1.05), 5, 14)
		return
	var axis := 0                                                    # its longest side is the way it runs, its shortest the way it looks
	if e.y > e[axis]:
		axis = 1
	if e.z > e[axis]:
		axis = 2
	var thin := (axis + 1) % 3
	if e[(axis + 2) % 3] < e[thin]:
		thin = (axis + 2) % 3
	var other := 3 - axis - thin
	var way := Vector3.ZERO
	way[axis] = e[axis]
	var up := Vector3.ZERO
	up[thin] = 1.0
	if e[other] <= 0.6 and (role == "cord" or float(k.kinds.get(role, FineCraft.WOOD)) == FineCraft.METAL):
		k.rod(role, [c - way, c + way], 0.3, 5)
		return
	var n_of := clampi(roundi(e[other] * 2.0 / 4.5), 1, 7) if float(k.kinds.get(role, FineCraft.WOOD)) == FineCraft.WOOD else 1      # a broad board is several
	var over := Vector3.ZERO
	over[other] = e[other]
	for j in n_of:
		var m := c + over * ((float(j) + 0.5) / float(n_of) * 2.0 - 1.0)
		k.bar(role, m - way, m + way, up, e[other] / float(n_of) - (0.05 if n_of > 1 else 0.0), e[thin], {"segs": clampi(roundi(e[axis] / 5.0), 1, 5), "strips": clampi(roundi(e[other] / float(n_of)), 1, 4), "edge": 0.28})
