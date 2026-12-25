class_name CtYard
extends RefCounted
## What stands about cloud CT's places, and where: a kit of things (a woodpile, a well, a privy, a wrecked cart, a thorn, a cairn)
## set down by the place's seed on ground that is really empty, off every way he walks (from the spot to each thing an act is done
## at, along the `way` into a room, to where people stand). So two places of a kind differ in what one meets there and on which side.
## Call it last, when the hooks are known. Voxels; `turn` lays a thing along x or along z.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
## name -> half extents [a, b] in voxels
const FOOT := {"woodpile": [11, 5], "well": [9, 8], "hayrick": [9, 9], "rack": [11, 4], "hives": [13, 5], "line": [17, 3], "grindstone": [6, 5],
	"coop": [9, 8], "boulder": [8, 8], "stump": [6, 6], "privy": [7, 7], "butt": [4, 4], "pole": [3, 3], "thorn": [6, 6], "bed": [12, 7],
	"hurdles": [9, 4], "boat": [18, 7], "wreck": [15, 9], "cairn": [7, 7], "fence": [22, 2], "corner": [13, 13], "bench": [9, 4], "shed": [13, 10],
	"pit": [9, 9], "stones": [12, 5], "crowpole": [4, 4], "trough": [11, 4], "oven": [8, 8], "graves": [14, 9]}
const HOMELY: Array[String] = ["woodpile", "well", "hayrick", "rack", "hives", "line", "grindstone", "coop", "boulder", "stump", "privy", "butt", "thorn", "bed", "shed", "bench", "trough", "oven"]
const LONELY: Array[String] = ["boulder", "thorn", "cairn", "fence", "wreck", "stump", "corner", "stones", "crowpole", "pit", "bench", "graves"]


## Sets `n` of `pool` about. Returns their names.
static func about(c: PoiCanvas, spec: Dictionary, n: int, pool: Array) -> Array:
	var keep := ways(c, spec)
	var left := pool.duplicate()
	var out: Array = []
	var hx := int(c.half.x * 8.0) - 3
	var hz := int(c.half.y * 8.0) - 3
	while out.size() < n and not left.is_empty():
		var what := String(left.pop_at(c.rint(0, left.size() - 1)))
		var turn := c.r01() < 0.5
		var a := int(FOOT[what][1 if turn else 0])
		var b := int(FOOT[what][0 if turn else 1])
		if a >= hx or b >= hz:
			continue
		for _try in 40:
			var x := c.rint(-hx + a, hx - a)
			var z := c.rint(-hz + b, hz - b)
			var r := Rect2(x - a - 2, z - b - 2, a * 2 + 4, b * 2 + 4)
			if keep.any(func(k: Rect2) -> bool: return k.intersects(r)) or not empty(c, r):
				continue
			_draw(c, what, x, z, turn, spec)
			out.append(what)
			break
	return out


## Free ground for a thing of half extents (a, b), off every way: its middle, or (999, 999) where there is none.
static func spot_for(c: PoiCanvas, spec: Dictionary, a: int, b: int, front := -999) -> Vector2i:
	var keep := ways(c, spec)
	var hx := int(c.half.x * 8.0) - 3 - a
	var hz := int(c.half.y * 8.0) - 3 - b
	for _try in 60:
		if hx <= 0 or hz <= 0:
			break
		var x := c.rint(-hx, hx)
		var z := c.rint(maxi(-hz, front), hz)
		var r := Rect2(x - a - 2, z - b - 2, a * 2 + 4, b * 2 + 4)
		if not keep.any(func(k: Rect2) -> bool: return k.intersects(r)) and empty(c, r):
			return Vector2i(x, z)
	return Vector2i(999, 999)


## Where one stands at a thing of half extents (a, b) round `at`: on the side the spot is, `off` voxels clear of it; `aside`
## moves along that side.
static func beside(spec: Dictionary, at: Vector2i, a: int, b: int, off := 5, aside := 0) -> Vector2i:
	var d := (PoiBody.spot_of(String(spec["kind"])) * 8.0 - Vector2(at)).normalized()
	var t := minf(float(a + off) / maxf(absf(d.x), 0.001), float(b + off) / maxf(absf(d.y), 0.001))
	var p := Vector2(at) + d * t
	if absf(d.x) * float(b + off) > absf(d.y) * float(a + off):
		p.y += aside
	else:
		p.x += aside
	return Vector2i(int(p.x), int(p.y))


## The ground he walks: strips from the spot to what is done here, along the way in, round each person.
static func ways(c: PoiCanvas, spec: Dictionary) -> Array:
	var out: Array = []
	var sp := PoiBody.spot_of(String(spec["kind"])) * 8.0
	_strip(out, Vector2(sp.x, c.half.y * 8.0 + 8.0), sp)
	var last := sp
	for h: Dictionary in c.hooks:
		var q := Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) * 8.0
		match String(h["kind"]).get_slice(":", 0):
			"act":
				_strip(out, sp, q)
			"way", "inside":
				_strip(out, last, q)
				last = q
			_:
				out.append(Rect2(q - Vector2(5, 5), Vector2(10, 10)))
	return out


static func _strip(out: Array, a: Vector2, b: Vector2) -> void:
	var n := maxi(int(a.distance_to(b) / 5.0), 1)
	for i in n + 1:
		out.append(Rect2(a.lerp(b, float(i) / n) - Vector2(6, 6), Vector2(12, 12)))


static func empty(c: PoiCanvas, r: Rect2) -> bool:
	for k in range(int(r.position.y), int(r.end.y) + 1, 2):
		for i in range(int(r.position.x), int(r.end.x) + 1, 2):
			if c.vol.get_column_top(c.cx + i, c.cz + k) >= c.gy:
				return false
	return true


## A box given along the thing's own long axis `a` and across it `b`.
static func _b(c: PoiCanvas, role: String, x: int, z: int, t: bool, a0: int, y0: int, b0: int, a1: int, y1: int, b1: int) -> void:
	if t:
		B.box(c, role, x + b0, y0, z + a0, x + b1, y1, z + a1)
	else:
		B.box(c, role, x + a0, y0, z + b0, x + a1, y1, z + b1)


static func _v(x: int, z: int, t: bool, a: float, y: float, b: float) -> Vector3:
	return Vector3(x + b, y, z + a) if t else Vector3(x + a, y, z + b)


static func _draw(c: PoiCanvas, what: String, x: int, z: int, t: bool, spec: Dictionary) -> void:
	var old := float(spec.get("wear", 0.0)) > 0.6
	match what:
		"woodpile":
			var hv := c.rint(4, 9)
			for y in range(0, hv, 2):
				for q in 10 - y / 2:
					_b(c, "bark" if (q + y) % 3 else "plank", x, z, t, -10 + y / 2 + q * 2, y, -4, -9 + y / 2 + q * 2, y + 1, 4)
			for e: int in [-11, 11]:
				_b(c, "timber", x, z, t, e, 0, 0, e, hv + 2, 0)
		"well":
			c.ring("stone", c.cx + x, c.cz + z, 6.4, 4.0, c.gy, c.gy + 6)
			c.disc("dark", c.cx + x, c.cz + z, 4.0, c.gy, c.gy, 1)
			if not old:
				for e2: int in [-7, 7]:
					_b(c, "timber", x, z, t, e2, 0, 0, e2, 18, 0)
				_b(c, "timber", x, z, t, -7, 14, 0, 7, 15, 0)
				for l in 5:
					_b(c, "roof", x, z, t, -9, 18 + l, -5 + l, 9, 18 + l, 5 - l)
		"hayrick":
			c.cone("straw", c.cx + x, c.cz + z, c.gy, 7, 6.0, 8.0)
			c.cone("straw", c.cx + x, c.cz + z, c.gy + 7, c.rint(9, 15), 8.0, 1.0)
		"rack":
			for e3: int in [-9, 9]:
				B.rod(c, "timber", _v(x, z, t, e3, 0, -3), _v(x, z, t, e3, 13, 0), 2)
				B.rod(c, "timber", _v(x, z, t, e3, 0, 3), _v(x, z, t, e3, 13, 0), 2)
			_b(c, "timber", x, z, t, -10, 13, 0, 11, 14, 1)
			for q2 in 4:
				_b(c, "hide" if q2 % 2 else "canvas", x, z, t, -7 + q2 * 4, 6 + c.rint(0, 3), 0, -5 + q2 * 4, 12, 0)
		"hives":
			_b(c, "plank", x, z, t, -12, 3, -3, 12, 4, 3)
			for e4: int in [-10, 0, 10]:
				_b(c, "timber", x, z, t, e4, 0, -2, e4 + 1, 2, 2)
			for q3 in 4:
				var h := _v(x, z, t, -9 + q3 * 6, 0, 0)
				c.cone("straw", c.cx + int(h.x), c.cz + int(h.z), c.gy + 5, 5, 2.6, 1.0)
		"line":
			for e5: int in [-16, 16]:
				_b(c, "timber", x, z, t, e5, 0, 0, e5, 14, 0)
			_b(c, "rope", x, z, t, -16, 13, 0, 16, 13, 0)
			for q4 in 4:
				_b(c, "canvas" if q4 % 2 else "cloth", x, z, t, -13 + q4 * 7, 7 + q4 % 3, 0, -9 + q4 * 7, 12, 0)
		"grindstone":
			for e6: int in [-3, 3]:
				_b(c, "timber", x, z, t, -4, 0, e6, -4, 7, e6)
				_b(c, "timber", x, z, t, 4, 0, e6, 4, 7, e6)
				_b(c, "timber", x, z, t, -5, 7, e6, 5, 7, e6)
			B.wheel(c, "stone", x - (1 if t else 0), 7, z - (0 if t else 1), 4, "x" if t else "z")
			_b(c, "timber", x, z, t, 0, 7, -3, 0, 7, 3)
		"coop":
			_b(c, "plank", x, z, t, -7, 3, -5, 7, 9, 5)
			for q5: Array in [[-7, -5], [7, -5], [-7, 5], [7, 5]]:
				_b(c, "timber", x, z, t, q5[0], 0, q5[1], q5[0], 9, q5[1])
			for l2 in 6:
				_b(c, "roof", x, z, t, -8, 10 + l2 / 2, -6 + l2, 8, 11 + l2 / 2, 6 - l2)
			_b(c, "dark", x, z, t, -1, 4, 5, 2, 7, 5)
		"boulder":
			B.lump(c, "rubble", Vector3(x, c.rint(0, 3), z), Vector3(c.rrange(4, 8), c.rrange(4, 10), c.rrange(4, 8)), 0.3)
		"stump":
			B.lump(c, "bark", Vector3(x, 1, z), Vector3(4, c.rint(3, 6), 4), 0.15)
			B.limb(c, "bark", Vector3(x, 0, z), Vector3(x + 6, -1, z + 4), 1.6, 0.8)
		"privy":
			_b(c, "plank", x, z, t, -5, 0, -5, 5, 16, 5)
			_b(c, "door", x, z, t, -3, 1, 6, 3, 14, 6)
			_b(c, "dark", x, z, t, 0, 11, 6, 1, 12, 6)
			for l3 in 7:
				_b(c, "roof", x, z, t, -7, 17 + l3 / 2, -7 + l3 * 2, 7, 18 + l3 / 2, -6 + l3 * 2)
		"butt":
			B.barrel(c, x, z, 0, 9)
			c.disc("water", c.cx + x, c.cz + z, 1.6, c.gy + 8, c.gy + 8, 1)
		"pole":
			B.box(c, "timber", x, 0, z, x + 1, c.rint(24, 34), z + 1)
		"thorn":
			var top := Vector3(x + c.rrange(-5, 5), c.rrange(16, 30), z + c.rrange(-5, 5))
			B.limb(c, "deadwood", Vector3(x, -2, z), top, 2.4, 1.1)
			for q6 in 6:
				var f := Vector3(x, 0, z).lerp(top, 0.45 + q6 * 0.1)
				var g := q6 * 2.3 + top.x
				B.limb(c, "deadwood", f, f + Vector3(cos(g) * 9.0, 5.0, sin(g) * 9.0), 1.3, 0.6)
				if not old:
					B.lump(c, "leaf", f + Vector3(cos(g) * 9.0, 6.0, sin(g) * 9.0), Vector3(4, 2.4, 4), 0.5)
		"bed":
			for q7 in 2:
				_b(c, "soil", x, z, t, -11, 0, -6 + q7 * 7, 11, 1, -2 + q7 * 7)
				for i in range(-10, 11, 4):
					_b(c, ["leaf", "crop", "accent"][absi(i + q7) % 3], x, z, t, i, 2, -5 + q7 * 7, i + 1, c.rint(3, 6), -4 + q7 * 7)
		"hurdles":
			for q8 in 3:
				B.rod(c, "timber", _v(x, z, t, -8, 0, -3 + q8 * 2), _v(x, z, t, -8, 9, -1 + q8 * 2), 1)
				_b(c, "bark", x, z, t, -8, 1, -3 + q8 * 2, 8, 7, -3 + q8 * 2)
		"boat":
			for y2 in 6:
				_b(c, "plank" if y2 % 2 else "timber", x, z, t, -17 + y2 * 2, y2, -5 + y2, 17 - y2 * 2, y2, 5 - y2)
		"wreck":
			B.wheel(c, "timber", x + (0 if t else -9), 5, z + (-9 if t else 0), 5, "x" if t else "z")
			_b(c, "plank", x, z, t, -8, 2, -6, 10, 3, 6)
			B.rod(c, "timber", _v(x, z, t, -9, 5, 4), _v(x, z, t, 13, 0, 4), 2)
			B.rod(c, "timber", _v(x, z, t, -9, 5, -4), _v(x, z, t, 13, 0, -4), 2)
			_b(c, "timber", x, z, t, -4, 4, 6, 8, 7, 6)
		"cairn":
			var ch := c.rint(8, 22)
			c.cone("rubble", c.cx + x, c.cz + z, c.gy, ch, 6.0, 1.2)
			B.box(c, "stone", x - 1, ch, z, x + 1, ch + 1, z + 1)
		"fence":
			for q9 in 8:
				if c.r01() < 0.75:
					_b(c, "timber", x, z, t, -21 + q9 * 6, 0, 0, -21 + q9 * 6, c.rint(6, 10), 0)
			_b(c, "timber", x, z, t, -21, 5, 0, 21 - c.rint(0, 16), 5, 0)
		"corner":
			for a in range(-12, 13):
				var hh := maxi(int(16.0 * (1.0 - float(a + 12) / 26.0)) + c.rint(-2, 2), 1)
				B.box(c, "stone", x + a, 0, z - 12, x + a, hh, z - 10)
				if a > -10:
					B.box(c, "stone", x - 12, 0, z + a, x - 10, hh, z + a)
			B.lump(c, "rubble", Vector3(x + 1, 0, z + 1), Vector3(7, 3, 6), 0.5)
		"bench":
			_b(c, "plank", x, z, t, -8, 4, -2, 8, 4, 2)
			for e7: int in [-6, 6]:
				_b(c, "timber", x, z, t, e7, 0, -1, e7, 3, 1)
		"shed":
			for q10: Array in [[-11, -8], [11, -8], [-11, 8], [11, 8]]:
				_b(c, "timber", x, z, t, q10[0], 0, q10[1], q10[0], 12 if q10[1] > 0 else 16, q10[1])
			_b(c, "plank", x, z, t, -11, 0, -8, 11, 15, -8)
			for b2 in range(-10, 11):
				_b(c, "roof", x, z, t, -13, 16 - (b2 + 10) / 5, b2, 13, 17 - (b2 + 10) / 5, b2)
			_b(c, "straw", x, z, t, -9, 0, -6, 2, 4, 0)
		"pit":
			for q11 in 10:
				B.lump(c, "soil", Vector3(x + cos(q11 * TAU / 10.0) * 7.0, 0, z + sin(q11 * TAU / 10.0) * 7.0), Vector3(2.6, c.rrange(2, 4), 2.6), 0.3)
		"stones":
			for q12 in c.rint(2, 4):
				_b(c, "stone", x, z, t, -11 + q12 * 7, 0, -2, -8 + q12 * 7, c.rint(6, 20), 1)
		"crowpole":
			B.limb(c, "deadwood", Vector3(x, -2, z), Vector3(x + 2, c.rint(18, 30), z), 1.5, 0.9)
			B.box(c, "timber", x - 3, 14, z, x + 5, 14, z)
		"trough":
			_b(c, "timber", x, z, t, -10, 0, -3, 10, 4, 3)
			_b(c, "water", x, z, t, -9, 4, -2, 9, 4, 2)
		"oven":
			c.cone("stone", c.cx + x, c.cz + z, c.gy, 5, 7.0, 6.0)
			c.cone("wall", c.cx + x, c.cz + z, c.gy + 5, 7, 6.0, 1.5)
			_b(c, "dark", x, z, t, -2, 5, 5, 2, 8, 7)
		"graves":
			for q13 in 3:
				_b(c, "soil", x, z, t, -12 + q13 * 9, 0, -5, -8 + q13 * 9, 1, 6)
				_b(c, "timber" if c.r01() < 0.6 else "stone", x, z, t, -10 + q13 * 9, 0, -8, -9 + q13 * 9, c.rint(5, 10), -8)
