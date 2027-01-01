extends RefCounted
## The small buildings about a place: a lean-to, a privy, a hen house, an oven, a rick, a winter's wood, a dog's box. Each says from
## every side what it is, whose work is done in it and what lies there, and no side of it is one smooth board (docs/cloud/ct/OUTBUILDINGS.md,
## test_outbuildings.gd). Drawn in a frame of its own: `a` along it, `b` out of its open side, which looks toward him who comes.
## No draw of the canvas' own chance is spent here: what stands round it stays where it stood.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const S := PoiCanvas.S
const SEEN := &"ct_outbuildings"      # what the yard kit set down and the way it looks, for whoever asks (the test): [{what, x, z, looks}]
## What a lean-to is for, by the kind of place it stands at.
const WORK := {"shepherd_hut": "lambing", "witch_hut": "herbs", "lighthouse": "oil", "nomad_camp": "saddles", "leper_colony": "spades",
	"hermit_cottage": "apples", "windmill": "sacks", "woodcutters_camp": "bunks", "hunting_lodge": "saddles"}


## The frame of one thing at column (x, z): `turned` lays its `a` along z, `to` (1 or -1) is the way its open side looks.
class Frame:
	var c: PoiCanvas
	var x := 0
	var z := 0
	var turned := false
	var to := 1
	var last := 0                     # the shade laid before: two boards side by side are never one

	func _init(on: PoiCanvas, px: int, pz: int, is_turned := false, looks := 1) -> void:
		c = on
		x = px
		z = pz
		turned = is_turned
		to = looks

	func h(p: int, q := 0, r := 0) -> float:
		return c.h(x * 7 + p, z * 5 + q, r + 401)

	func box_id(id_v: int, a0: int, y0: int, b0: int, a1: int, y1: int, b1: int) -> void:
		if turned:
			c.fill_id(id_v, c.cx + x + to * b0, c.gy + y0, c.cz + z + a0, c.cx + x + to * b1, c.gy + y1, c.cz + z + a1)
		else:
			c.fill_id(id_v, c.cx + x + a0, c.gy + y0, c.cz + z + to * b0, c.cx + x + a1, c.gy + y1, c.cz + z + to * b1)

	func box(role: String, a0: int, y0: int, b0: int, a1: int, y1: int, b1: int) -> void:
		box_id(c.shade(role, x + a0 * 3, y0, z + b0 * 3), a0, y0, b0, a1, y1, b1)

	func cut(a0: int, y0: int, b0: int, a1: int, y1: int, b1: int) -> void:
		box_id(0, a0, y0, b0, a1, y1, b1)

	## Another shade than the last one and, where there is a choice, than what it lies on: of `role`, and now and then of wood gone grey.
	func other(role: String, n: int, grey := 0.0, under := PackedInt32Array()) -> int:
		var of := c.ids("deadwood" if h(n, 3, 7) < grey else role)
		var q := mini(int(h(n, 5, 9) * of.size()), of.size() - 1)
		var best := q
		var least := 999
		for t in of.size():
			var at := (q + t) % of.size()
			var hit := under.count(of[at]) + (500 if of[at] == last else 0)
			if hit < least:
				least = hit
				best = at
		q = best
		last = of[q]
		return last

	## Voxels from the canvas' middle, as the brushes ask for them.
	func v(a: float, y: float, b: float) -> Vector3:
		return Vector3(x + to * b, y, z + a) if turned else Vector3(x + a, y, z + to * b)

	func rod(role: String, p: Vector3, q: Vector3, thick := 1) -> void:
		B.rod(c, role, v(p.x, p.y, p.z), v(q.x, q.y, q.z), thick)

	func yaw() -> float:
		return (PI * 0.5 if to > 0 else -PI * 0.5) if turned else (0.0 if to > 0 else PI)

	## Something finer than a voxel (PoiFine), its own +z out of the open side; `at` in voxels of the frame.
	func fine(what: String, at: Vector3, more := {}, spin := 0.0, lean := 0.0) -> void:
		if PoiFine.on(c):
			PoiFine.put(c, what, (Vector3(0.5, 0.0, 0.5) + v(at.x, at.y, at.z)) * S, Basis(Vector3.UP, yaw() + spin) * Basis(Vector3.RIGHT, lean), more)


## A hand's tool, a jar, a loaf: carved, and nothing one is stopped by.
static func _hang(f: Frame, kind: String, at: Vector3, spin := 0.0, lean := 0.0) -> void:
	f.fine("ct_" + kind, at, {"draw": _tool.bind(kind), "solid": false}, spin, lean)


## The same for what one is stopped by: `size` its box in metres, its foot at `at`.
static func _stand(f: Frame, kind: String, at: Vector3, size: Vector3, spin := 0.0) -> void:
	f.fine("ct_" + kind, at, {"draw": _tool.bind(kind), "size": size, "stops": [[Vector3(0, size.y * 0.5, 0), size]]}, spin)


## What the other lanes' places ask of the common symbols by name ("lean_to", "logpile", "haystack": w_draw.put), on the same ground and with
## the same of it taken. False: the symbol draws it (on a slope, in a ruin).
static func instead(c: PoiCanvas, name: String, x: float, z: float, rot: int, p: Dictionary) -> bool:
	if not name in ["lean_to", "logpile", "haystack"] or not PoiFine.on(c) or c.ground_m(x, z) != c.gy or c.state in ["ruined", "abandoned"]:
		return false
	var i := c.vi(x) - c.cx
	var k := c.vk(z) - c.cz
	var turned := (rot & 1) == 1
	match name:
		"lean_to":
			var w := float(p.get("w", 3.4)) * 0.5 + 0.4
			var d := float(p.get("d", 2.4)) * 0.5 + 0.4
			shed(c, i, k, turned, -1 if rot >= 2 else 1, String(p.get("work", "")))
			c.take(x, z, d if turned else w, w if turned else d)
		"logpile":
			var ln := float(p.get("len", 2.5))
			var rows := int(p.get("rows", 3))
			var f := Frame.new(c, i, k, turned, 1)
			var wide := float(rows + 1) * 0.4
			f.fine("ct_logs", Vector3(-0.5, 0, -0.5), {"draw": _tool.bind("logs"), "size": Vector3(ln, float(rows), wide),
				"stops": [[Vector3(0, 0.2, 0), Vector3(ln, 0.4, wide)], [Vector3(0, 0.2 + float(rows) * 0.17, 0), Vector3(ln, float(rows) * 0.34, wide * 0.5)]]})
			_hang(f, "chips", Vector3(int(ln * 4.0) + 2, 0, 0))
			c.take(x, z, wide * 0.5 + 0.3 if turned else ln * 0.5 + 0.3, ln * 0.5 + 0.3 if turned else wide * 0.5 + 0.3)
		"haystack":
			rick(c, i, k, false, 1, 10 + int(c.h(i, k, 402) * 4.0))
			var r := float(p.get("r", 1.3)) + 0.3
			c.take(x, z, r, r)
	return true


# ------------------------------------------------------------------ boards and roofs

## Boards on end, two or three voxels each, no two neighbours of one shade: along `a` at depth b, or along `b` at a (`side`). Their heads
## are not level; `gaps`: how many stand off from the next; `gone`: how many are missing.
static func boards(f: Frame, side: bool, from: int, to: int, at: int, y0: int, y1: int, role := "plank", gaps := 0.15, gone := 0.0, grey := 0.25, level := false) -> void:
	var p := from
	var n := 0
	while p <= to:
		var key := at * 31 + n * 7 + (500 if side else 0)
		var e := mini(p + (1 if f.h(key, 1) < 0.45 else 2), to)
		var head := y1 - (1 if not level and f.h(key, 2) < 0.35 else 0)
		var id_v := f.other(role, key, grey)
		if f.h(key, 4) >= gone or p == from or e == to:
			if side:
				f.box_id(id_v, at, y0, p, at, head, e)
			else:
				f.box_id(id_v, p, y0, at, e, head, at)
		p = e + 1 + (1 if f.h(key, 6) < gaps and e < to - 2 else 0)
		n += 1


## A roof from (b0, y0) to (b1, y1), laid from its low edge up, each course over the one before: "boards" or "bark" in lengths; stones
## or a pole hold it down. (Straw on so flat a roof is one yellow lid, and rots; sod counts as ground, and the trodden way is laid on it.)
static func lapped(f: Frame, a0: int, a1: int, b0: int, y0: int, b1: int, y1: int, stuff: String, old := false) -> void:
	var deep := 3
	var role := "plank" if stuff == "boards" else "bark"
	var n := ceili(float(absi(b1 - b0) + 1) / float(deep))
	var way := signi(b1 - b0)
	var below := PackedInt32Array()                      # what lies under each step of the course before
	below.resize(a1 - a0 + 2)
	for q in n:
		var lo := b0 + way * q * deep
		var hi := b0 + way * mini(q * deep + deep - 1, absi(b1 - b0))
		var y := roundi(lerpf(float(y0), float(y1), float(q) / float(maxi(n - 1, 1))))
		var a := a0 - 1
		while a <= a1:
			var key := q * 41 + a * 3 + 900
			var e := mini(a + 6 + int(f.h(key, 1) * 4.0), a1)
			if a1 - e < 3:
				e = a1
			var id_v := f.other(role, key, 0.3 if stuff == "boards" else 0.12, below.slice(a - a0 + 1, e - a0 + 2))
			for i in range(a, e + 1):
				below[i - a0 + 1] = id_v
			if not (old and f.h(key, 8) < 0.14):
				f.box_id(id_v, maxi(a, a0), y, lo, e, y + 1, hi)
			a = e + 1
	# what holds it: two poles along it, and stones in its lower half
	var mid := (b0 + b1) / 2
	var ym := roundi(lerpf(float(y0), float(y1), 0.5)) + 2
	if stuff == "bark":
		f.box("timber", a0, ym, mid, a1, ym, mid)
	elif stuff == "boards":
		for s in 3:
			var sa := a0 + 3 + int(f.h(s, 21) * float(a1 - a0 - 6))
			var sb := b0 + way * (1 + int(f.h(s, 22) * 5.0))
			var top := roundi(lerpf(float(y0), float(y1), float(absi(sb - b0)) / float(maxi(absi(b1 - b0), 1)))) + 2
			f.box("stone", sa, top, sb, sa + 1 + int(f.h(s, 23) * 2.0), top, sb + way)


## What a small roof is laid with among these people.
static func stuff_of(f: Frame) -> String:
	return "boards" if f.h(1, 77) < (0.35 if String(f.c.g("roof")) in ["turf", "palmthatch", "reed"] else 0.7) else "bark"


# ------------------------------------------------------------------ the buildings

## A lean-to, 2.9 m by 2.1: a boarded back with a mended board, rails that show, posts at the corners, sides boarded half way or wattled;
## open to the front. What hangs and lies in it is the work of this place.
static func shed(c: PoiCanvas, x: int, z: int, turned: bool, to: int, work: String, old := false) -> void:
	var f := Frame.new(c, x, z, turned, to)
	var back := 9 + int(f.h(2) * 3.0)
	var front := 15
	for q: Array in [[-11, -8, back], [10, -8, back], [-11, 7, front - 1], [10, 7, front - 1]]:
		f.box("timber", q[0], 0, q[1], q[0] + 1, q[2], q[1] + 1)
	f.box("stone", -12, 0, -9, -10, 0, -7)               # two corner stones show under the back posts
	f.box("stone", 10, 0, -9, 12, 0, -7)
	boards(f, false, -9, 9, -8, 0, back, "plank", 0.2, 0.12 if old else 0.0)
	for y: int in [3, back - 2]:                         # the rails are nailed on from outside
		f.box("timber", -11, y, -9, 11, y, -9)
	var m := -7 + int(f.h(3) * 11.0)                     # the mended board: new wood, across
	f.box_id(c.ids("straw")[2], m, back - 5, -9, m + 4 + int(f.h(4) * 3.0), back - 4, -9)
	var wattled := f.h(5) < 0.4
	for a: int in [-11, 11]:
		var high := 7 if f.h(a, 6) < 0.6 else 11
		if wattled:
			for y2 in range(0, high + 1):
				for s in 3:
					f.box_id(f.other("bark" if (y2 + s) % 2 else "deadwood", y2 * 5 + s + a), a, y2, -6 + s * 4 + (y2 % 2) * 2, a, y2, mini(-3 + s * 4 + (y2 % 2) * 2, 6))
			for b: int in [-2, 3]:
				f.box("timber", a, 0, b, a, high + 1, b)
		else:
			boards(f, true, -6, 6, a, 0, high, "plank", 0.1, 0.1 if old else 0.0)
			f.box("timber", a, high + 1, -6, a, high + 1, 6)
	f.box("timber", -11, front, 7, 11, front, 8)
	for a2: int in [-11, -4, 3, 11]:                     # rafters, their ends out at the back
		f.rod("timber", Vector3(a2, back, -9), Vector3(a2, front, 8), 1)
	lapped(f, -13, 13, -10, back, 10, front + 1, stuff_of(f), old)
	_inside(f, work, old)
	c.add_struct(c.cx + x - 13, c.cz + z - 13, c.cx + x + 13, c.cz + z + 13, c.gy, c.gy + front + 3, 0.6)


## What a lean-to holds.
static func _inside(f: Frame, work: String, old: bool) -> void:
	for s in 4:
		_hang(f, "litter", Vector3(-7 + s * 5, 0, -4 + int(f.h(s, 31) * 8.0)), f.h(s, 32) * 3.0)
	if old:
		f.box("straw", -8, 0, -6, 0, 1, -2)
		_hang(f, "fork", Vector3(6, 0, -5), 0.3, -0.16)
		return
	match work:
		"lambing":                                       # deep straw behind a hurdle, a rack of hay, shears and a pail
			for q0 in 5:
				_hang(f, "hay", Vector3(-8 + (q0 % 3) * 3, 0, -5 + (q0 / 3) * 5 + q0 % 2), f.h(q0, 33) * 3.0)
			f.box("timber", 0, 0, -6, 0, 6, -6)
			f.box("timber", 0, 0, 5, 0, 6, 5)
			for y: int in [2, 5]:
				f.box("bark" if y == 2 else "timber", 0, y, -6, 0, y, 5)
			f.box("timber", 3, 7, -6, 9, 7, -5)
			for q9 in 3:
				_hang(f, "hay", Vector3(4 + q9 * 2, 7, -6), f.h(q9, 34) * 3.0)
			f.box("canvas", 7, 0, -6, 9, 3, -4)
			_hang(f, "shears", Vector3(3, 6, -7))
			_hang(f, "pail", Vector3(4, 0, 3))
			_hang(f, "crook", Vector3(10, 0, 4), 0.6, -0.1)
		"herbs":                                         # bundles head down from a pole, jars on a board, a sieve
			f.box("timber", -10, 11, 2, 10, 11, 2)
			for q in 7:
				_hang(f, "bundle", Vector3(-9 + q * 3, 11, 2), f.h(q, 41) * 3.0)
			f.box("plank", -9, 6, -7, 5, 6, -5)
			for q2 in 4:
				_hang(f, "jar", Vector3(-8 + q2 * 3, 7, -6))
			f.fine("basket", Vector3(6, 0, -3), {"r": 0.28, "h": 0.4})
			f.box("bark", -8, 0, -5, -3, 2, -3)
		"oil":                                           # casks on a cradle, a coil of hawser, a lantern to be mended
			f.box("timber", -9, 0, -6, 3, 0, -6)
			f.box("timber", -9, 0, -2, 3, 0, -2)
			for q3 in 3:
				f.fine("barrel", Vector3(-7 + q3 * 5, 1, -4), {"h": 0.85, "r": 0.28})
			_hang(f, "coil", Vector3(7, 7, -7))
			_hang(f, "coil", Vector3(6, 0, 1), 0.0, -PI * 0.5)
			_hang(f, "jar", Vector3(9, 0, -6))
			_hang(f, "jar", Vector3(8, 0, -5))
		"saddles":                                       # two saddles on a rail, bridles on pegs, a hide over the side
			f.box("timber", -8, 7, -3, 4, 7, -3)
			for a2: int in [-8, 4]:
				f.box("timber", a2, 0, -3, a2, 6, -3)
			for q4 in 2:
				_hang(f, "saddle", Vector3(-5 + q4 * 6, 8, -3), PI * 0.5)
			f.box("hide", 7, 3, -7, 10, 8, -7)
			_hang(f, "coil", Vector3(-9, 7, -7))
			f.fine("basket", Vector3(8, 0, -3), {"r": 0.3, "h": 0.45})
		"spades":                                        # a row of tools on pegs, each in its place, seed in a tray
			for q5 in 5:
				_hang(f, ["spade", "rake", "fork", "scythe", "spade"][q5], Vector3(-8 + q5 * 3, 0, -6), 0.1 * float(q5 - 2), -0.07)
			f.box("plank", 6, 5, -7, 10, 5, -4)
			f.box("crop", 7, 6, -6, 9, 6, -5)
			f.fine("basket", Vector3(-7, 0, 2), {"r": 0.3, "h": 0.4})
		"apples":                                        # apples on slatted shelves, a ladder, a basket half full
			for y3: int in [3, 6, 9]:
				f.box("plank", -9, y3, -7, 4, y3, -4)
				for a3 in range(-8, 4, 2):
					if f.h(a3, y3, 51) < 0.75:
						f.box("accent" if f.h(a3, y3, 52) < 0.5 else "crop", a3, y3 + 1, -6 + (a3 & 1), a3, y3 + 1, -6 + (a3 & 1))
			for a4: int in [-9, 4]:
				f.box("timber", a4, 0, -4, a4, 10, -4)
			for a5: int in [7, 9]:
				f.rod("timber", Vector3(a5, 0, -2), Vector3(a5, 12, -6))
			for s2 in 4:
				f.box("timber", 7, 2 + s2 * 3, -3 - s2, 9, 2 + s2 * 3, -3 - s2)
			f.fine("basket", Vector3(0, 0, 1), {"r": 0.28, "h": 0.4})
		"sacks":                                         # meal in sacks on a pallet, a shovel, a hand barrow's wheel
			f.box("plank", -9, 0, -6, 3, 0, -1)
			for q6 in 5:
				var sa := -8 + (q6 % 3) * 4 + (2 if q6 > 2 else 0)
				B.lump(f.c, "canvas", f.v(sa + 1, 3 + (4 if q6 > 2 else 0), -3), Vector3(2.4, 2.6, 2.4), 0.12)
			_hang(f, "spade", Vector3(7, 0, -6), 0.2, -0.08)
			f.fine("wheel", Vector3(9, 3, 2), {"r": 0.38}, PI * 0.5)
		"bunks":                                         # the crew sleeps here: two beds of bracken under blankets, a pot, a coat on its peg
			for q8 in 2:
				var ba := -9 + q8 * 9
				f.box("timber", ba, 0, -6, ba, 1, 5)
				f.box("timber", ba + 6, 0, -6, ba + 6, 1, 5)
				for q9 in 3:
					_hang(f, "litter", Vector3(ba + 3, 1, -5 + q9 * 4), f.h(ba, q9, 36) * 3.0)
				f.box("leaf", ba + 1, 0, -6, ba + 5, 0, 5)
				f.box("hide" if q8 == 0 else "cloth", ba + 1, 1, -2, ba + 5, 1, 5)
				f.box("canvas", ba + 1, 1, -6, ba + 5, 2, -5)
			f.fine("coat", Vector3(8, 3, -7), {"solid": false}, PI)
			_hang(f, "saw", Vector3(0, 7, -7))
			_hang(f, "pail", Vector3(8, 0, 4))
		_:                                               # saws: billets, a saw on its pegs, an axe in a block
			_stand(f, "billets", Vector3(-5, 0, -4), Vector3(1.2, 0.75, 0.8))
			_hang(f, "saw", Vector3(5, 7, -7))
			f.c.disc("bark", f.c.cx + int(f.v(6, 0, 1).x), f.c.cz + int(f.v(6, 0, 1).z), 2.3, f.c.gy, f.c.gy + 3, 4)
			_hang(f, "axe", Vector3(6, 4, 1), 0.7, 0.35)


## A privy, 1.4 m square: boards on end over a stone sill, a ledged door with a moon cut in it, ajar where it is in use; a tub of ash with
## its scoop, dock leaves on a nail; the hatch the night soil goes out by is at the back.
static func privy(c: PoiCanvas, x: int, z: int, turned: bool, to: int, old := false) -> void:
	var f := Frame.new(c, x, z, turned, to)
	for side: Array in [[-5, -5, 5, -5], [-5, 5, 5, 5], [-5, -5, -5, 5], [5, -5, 5, 5]]:
		B.stones(c, "stone", int(f.v(side[0], 0, side[1]).x), 0, int(f.v(side[0], 0, side[1]).z), int(f.v(side[2], 0, side[3]).x), 0, int(f.v(side[2], 0, side[3]).z))
	boards(f, false, -4, 4, -5, 1, 13, "plank", 0.0, 0.1 if old else 0.0, 0.25, true)
	for a: int in [-5, 5]:
		boards(f, true, -4, 4, a, 1, 14, "plank", 0.0, 0.1 if old else 0.0)
		f.box("timber", a, 7, -4, a + signi(a), 7, 4)
		for b: int in [-5, 5]:
			f.box("timber", a, 0, b, a, 13 + int(b > 0) * 2, b)
	f.box("dark", -2, 1, -5, 2, 4, -5)                   # the hatch, its flap on a leather
	f.box("plank", -3, 5, -6, 3, 5, -6)
	f.box("timber", -4, 15, 5, 4, 15, 5)
	f.box("plank", -4, 0, -4, 4, 0, 4)                   # the floor, the seat, its hole
	f.box("plank", -4, 1, -4, 4, 4, -2)
	f.box("dark", -1, 4, -4, 1, 4, -3)
	var ajar := not old and f.h(11) < 0.45
	if ajar:                                             # the leaf stands out along the front
		boards(f, true, 5, 10, -4, 1, 14, "door", 0.0, 0.0, 0.1, true)
		f.box("timber", -5, 4, 6, -5, 4, 10)
		f.box("timber", -5, 11, 6, -5, 11, 10)
	elif not old:
		boards(f, false, -4, 4, 5, 1, 14, "door", 0.0, 0.0, 0.1, true)
		f.box("timber", -3, 4, 6, 3, 4, 6)               # its ledges and brace
		f.box("timber", -3, 11, 6, 3, 11, 6)
		f.rod("timber", Vector3(-3, 5, 6), Vector3(3, 10, 6))
		f.cut(0, 12, 5, 1, 13, 5)                        # the moon
		f.cut(-1, 13, 5, -1, 13, 5)
		f.box("rope", 3, 7, 6, 3, 8, 6)
	else:
		f.rod("door", Vector3(-4, 1, 7), Vector3(4, 1, 7), 1)      # it has fallen from its leathers
		boards(f, false, -2, 4, 6, 0, 1, "door", 0.0)
	lapped(f, -7, 7, -7, 14, 7, 17, "boards" if f.h(12) < 0.6 else stuff_of(f), old)
	_hang(f, "pail", Vector3(-4, 0, 6) if not ajar else Vector3(4, 0, 6))
	if not old:
		_hang(f, "bundle", Vector3(6, 11, 2))
	c.add_struct(c.cx + x - 7, c.cz + z - 7, c.cx + x + 7, c.cz + z + 7, c.gy, c.gy + 19, 0.7)


## A hen house on legs: lapped boards, a slatted front, a pop hole with its slide drawn up, a ladder of laths, nests in a box at the side
## with a lid, a pan of water and trodden ground with feathers.
static func coop(c: PoiCanvas, x: int, z: int, turned: bool, to: int, old := false) -> void:
	var f := Frame.new(c, x, z, turned, to)
	for a: int in [-7, 7]:
		for b: int in [-5, 4]:
			f.box("timber", a, 0, b, a, 10 + (2 if b > 0 else 0), b)
	f.box("timber", -7, 3, -5, 7, 3, 4)
	f.cut(-6, 3, -4, 6, 3, 3)
	f.box("plank", -6, 3, -4, 6, 3, 3)
	for y in range(4, 10, 2):                            # boards that lap, two voxels each
		f.box_id(f.other("plank", y, 0.3), -6, y, -5, 6, y + 1, -5)
		for a2: int in [-7, 7]:
			f.box_id(f.other("plank", y * 3 + a2, 0.3), a2, y, -4, a2, y + 1, 3)
	for a3 in range(-6, 7):                              # slats, and the dark between them
		if a3 in [-1, 0, 1]:
			continue
		if absi(a3) % 2 == 0 and not (old and f.h(a3, 61) < 0.4):
			f.box("plank", a3, 4, 4, a3, 11, 4)
	f.box("timber", -6, 11, 4, 6, 11, 4)
	f.box("timber", -2, 4, 4, -2, 11, 4)
	f.box("timber", 2, 4, 4, 2, 11, 4)
	f.box("door", -1, 9, 5, 1, 12, 5)                    # the slide, up
	f.box("straw", -6, 4, -4, 6, 4, 2)
	f.box("timber", -6, 6, -1, 6, 6, -1)                 # the perch
	for s in 2:
		f.rod("timber", Vector3(-1 + s * 2, 3, 4), Vector3(-1 + s * 2, 0, 7))
	f.box("plank", -1, 2, 5, 1, 2, 5)
	f.box("plank", -1, 1, 6, 1, 1, 6)
	f.box("plank", 8, 4, -3, 8, 6, 2)                    # the nest box and its lid
	f.box("timber", 8, 7, -4, 9, 7, 3)
	lapped(f, -8, 8, -6, 10, 6, 13, "boards" if f.h(13) < 0.5 else stuff_of(f), old)
	if not old:
		f.fine("basket", Vector3(-6, 0, 6), {"r": 0.16, "h": 0.2, "solid": false})
		_hang(f, "pan", Vector3(5, 0, 6))
		for q in 4:
			f.box("feather", -5 + int(f.h(q, 64) * 11.0), 0, 6 + q % 2, -5 + int(f.h(q, 64) * 11.0), 0, 6 + q % 2)
	c.add_struct(c.cx + x - 9, c.cz + z - 9, c.cx + x + 9, c.cz + z + 9, c.gy, c.gy + 15, 0.6)


## A bread oven: a drum of field stones with a nook for wood, a clay dome mended in two shades, sooted over its mouth, a slab before it with
## the last loaves, the peel and the rake leaning by.
static func oven(c: PoiCanvas, x: int, z: int, turned: bool, to: int, old := false) -> void:
	var f := Frame.new(c, x, z, turned, to)
	c.ring("stone", c.cx + x, c.cz + z, 7.0, 0.0, c.gy, c.gy + 4)
	c.cone("wall", c.cx + x, c.cz + z, c.gy + 5, 7, 6.2, 2.2)
	f.cut(-2, 0, 4, 2, 2, 7)                             # the nook, and what is to be burned next
	f.box("dark", -2, 0, 3, 2, 2, 3)
	for q in 3:
		f.box_id(f.other("bark", q + 70), -2 + q * 2, 0, 4, -2 + q * 2, 1, 6)
	f.box("stone", -4, 4, 5, 4, 4, 8)                    # the slab
	f.box("dark", -2, 5, 4, 2, 7, 6)                     # the mouth in its arch
	f.box("stone2", -3, 5, 6, -3, 8, 6)
	f.box("stone2", 3, 5, 6, 3, 8, 6)
	f.box("stone2", -2, 8, 6, 2, 8, 6)
	f.box("char", -2, 9, 4, 2, 10, 5)
	f.box("char", -1, 11, 3, 1, 11, 4)
	if old:
		f.box("moss", -4, 5, -5, 0, 7, -5)
		return
	f.box("ember", -1, 5, 5, 1, 5, 5)
	for q2 in 2:
		_hang(f, "loaf", Vector3(-3 + q2 * 6, 5, 7), f.h(q2, 71) * 2.0)
	_hang(f, "peel", Vector3(6, 0, 6), 0.5, -0.2)
	_hang(f, "pail", Vector3(-6, 0, 6))


## A rick of hay as it stands in winter: on a ring of stones, its thatch laid in three courses with a ragged eave, roped with a stone at each
## rope's end, a ladder at it, and before it what has been pulled out today, with the fork in it.
static func rick(c: PoiCanvas, x: int, z: int, turned: bool, to: int, top: int, old := false) -> void:
	var f := Frame.new(c, x, z, turned, to)
	for q in 7:
		var at := Vector2.from_angle(float(q) * TAU / 7.0 + 0.3) * 5.6
		c.fill("stone", c.cx + x + int(at.x), c.gy, c.cz + z + int(at.y), c.cx + x + int(at.x) + 1, c.gy, c.cz + z + int(at.y) + 1)
	var high := float(top) * S
	f.fine("ct_rick", Vector3(-0.5, 0, -0.5), {"draw": _tool.bind("rick"), "size": Vector3(1.1, high, 0.3 if old else 0.0),
		"stops": [[Vector3(0, 0.6, 0), Vector3(1.4, 1.2, 1.4)], [Vector3(0, 1.2 + high * 0.3, 0), Vector3(1.3, high * 0.6, 1.3)]]}, f.h(7) * TAU)
	if old:
		return
	f.fine("ct_stays", Vector3(0, 9, 0), {"draw": _tool.bind("stays"), "size": Vector3(1.1, high, 0), "solid": false})
	for q3 in 4:
		_hang(f, "hay", Vector3(-6 + q3 * 2, 0, 7 + q3 % 2), f.h(q3, 35) * 3.0)
	_hang(f, "ladder", Vector3(3, 0, 9), 0.0, -0.13)
	_hang(f, "fork", Vector3(-4, 0, 8), 0.4, -0.1)


## A winter's wood: split billets, their pale ends out, laid between stakes, slabs of bark on top with stones, chips, and the block with the
## axe in it. The last third of the winter's is gone where it is low.
static func woodpile(c: PoiCanvas, x: int, z: int, turned: bool, high: int, old := false) -> void:
	var f := Frame.new(c, x, z, turned, 1)
	_stand(f, "billets", Vector3(-3, 0, 0), Vector3(1.8, float(high) * S, 0.95))
	for e2: int in [-11, 5]:
		f.box("timber", e2, 0, -3, e2, high + 2, -3)
		f.box("timber", e2, 0, 3, e2, high + 2, 3)
	if not old and high > 4:
		for q in 3:
			f.box_id(f.other("bark", q + 190, 0.3), -11 + q * 5, high, -5, mini(-7 + q * 5, 5), high, 5)
		f.box("stone", -8, high + 1, -1, -7, high + 1, 1)
		f.box("stone", 1, high + 1, 0, 2, high + 1, 1)
	c.disc("bark", c.cx + int(f.v(8, 0, 1).x), c.cz + int(f.v(8, 0, 1).z), 2.2, c.gy, c.gy + 3, 4)
	if not old:
		_hang(f, "rings", Vector3(8, 4, 1))
		_hang(f, "axe", Vector3(8, 4, 1), 0.9, 0.4)
	for q2 in 3:
		_hang(f, "chips", Vector3(7 + int(f.h(q2, 81) * 3.0), 0, -2 + q2 * 3), f.h(q2, 82) * 3.0)


## The dog's box: boards, a round doorway worn pale, a roof of two boards a side with a batten, his sack, his bowl, his bone, a ring and a rope.
static func dog_box(c: PoiCanvas, x: int, z: int, to := 1) -> void:
	var f := Frame.new(c, x, z, false, to)
	boards(f, false, -5, 5, -5, 1, 7, "plank", 0.0, 0.0, 0.35)
	for a: int in [-6, 6]:
		boards(f, true, -5, 5, a, 1, 6, "plank", 0.0, 0.0, 0.35)
	boards(f, false, -5, 5, 5, 1, 7, "plank", 0.0, 0.0, 0.1)
	f.cut(-2, 1, 5, 2, 5, 5)
	f.cut(-1, 6, 5, 1, 6, 5)
	for a2: int in [-6, 6]:                              # it stands on two sleepers, off the wet
		f.box("timber", a2, 0, -5, a2, 0, 6)
	f.box("plank", -5, 0, -4, 5, 0, 4)
	f.box("canvas", -4, 1, -3, 3, 1, 3)
	f.box("hide", -3, 1, -2, 1, 1, 2)
	for s: int in [-1, 1]:                               # the roof, ridge along b
		for q in 4:
			var b := -6
			while b <= 7:
				var e := mini(b + 4 + int(f.h(q, b, 91 + s) * 3.0), 7)
				f.box_id(f.other("plank", q * 17 + b + s * 5, 0.4), s * (7 - q * 2), 7 + q, b, s * (6 - q * 2), 7 + q, e)
				b = e + 1
	f.box("plank", -3, 8, 5, 3, 9, 5)
	f.box("plank", -3, 8, -5, 3, 9, -5)
	f.box("timber", 0, 11, -6, 0, 11, 7)
	_hang(f, "pan", Vector3(5, 0, 9))
	_hang(f, "bone", Vector3(-4, 0, 9), 0.6)
	_hang(f, "coil", Vector3(7, 3, 4), PI * 0.5)


## A closed store against a house's wall: nobody goes in. `out`: the side its roof falls to (-1 or 1 along x). Boards on end over a stone foot
## (or stone, or logs), a roof in courses, a ledged door with its hasp, and what was set down beside it.
static func annex(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, hv: int, out: int, walls := "plank") -> void:
	var w := x1 - x0 + 1
	var mz := (z0 + z1) / 2
	var near := z0 - mz
	var far := z1 - mz
	var f := Frame.new(c, x1 if out > 0 else x0, mz, true, out)            # a along z, b out of it: the store lies from b = 1 - w to 0
	B.stones(c, "stone", x0, 0, z0, x1, 1 if walls != "stone" else hv - 1, z1)
	if walls == "plank":
		B.box(c, "dark", x0 + 1, 2, z0 + 1, x1 - 1, hv - 1, z1 - 1)
		boards(f, false, near, far, 0, 2, hv - 1, "plank", 0.1)
		for a2: int in [near, far]:
			boards(f, true, 1 - w, -1, a2, 2, hv - 1, "plank", 0.1)
			f.box("timber", a2, 2, 0, a2, hv - 1, 0)
	elif walls != "stone":
		B.bands(c, walls, x0, 2, z0, x1, hv - 1, z1, 2)
	for q in ceili(float(w + 3) / 3.0):                  # the roof, from the eave up
		var b1 := 2 - q * 3
		var b0 := maxi(b1 - 2, 1 - w)
		var y := hv + int(float(maxi(q * 3 - 2, 0)) * 0.5)
		if b1 <= 0 and y > hv:
			f.box("plank" if walls == "stone" else walls, near, hv, b0, far, y - 1, mini(b1, 0))
		var a := near - 2
		while a <= far + 2:
			var e := mini(a + 5 + int(f.h(a, q, 95) * 4.0), far + 2)
			f.box_id(f.other("plank", a * 3 + q * 11 + 300, 0.35), a, y, b0, e, y + 1, b1)
			a = e + 1
	var dh := mini(12, hv - 1)
	f.cut(-3, 1, 0, 3, dh, 0)
	boards(f, false, -3, 3, 0, 1, dh, "door", 0.0, 0.0, 0.1, true)
	for y2: int in [3, dh - 2]:
		f.box("timber", -3, y2, 1, 3, y2, 1)
	f.box(PoiCanvas.METAL, 2, 6, 1, 3, 6, 1)
	if far >= 8:
		f.fine("barrel", Vector3(far - 2, 0, 4), {"h": 0.8, "r": 0.27})
		_hang(f, "spade", Vector3(near + 2, 0, 2), 0.0, -0.08)


# ------------------------------------------------------------------ what hangs there, carved (PoiFine's chisel)

static func _tool(f: PoiFine, more: Dictionary, kind: String) -> void:
	var size: Vector3 = more.get("size", Vector3.ZERO)
	if f.coarse:                                         # from far off, only what is large
		if kind == "billets":
			f.box(Vector3(0, size.y * 0.5, 0), size, "bark")
		elif kind == "logs":
			_logs(f, size)
		elif kind == "rick":
			_rick_body(f, size)
		return
	var m := PoiCanvas.METAL
	match kind:
		"billets":                                       # round, halved or quartered, no two ends at one depth
			var y := 0.0
			while y < size.y - 0.05:
				var at := -size.x * 0.5
				var tall := f.rr(0.10, 0.14)
				while at < size.x * 0.5 - 0.06:
					var wide := f.rr(0.10, 0.17)
					var out := f.rr(-0.035, 0.035)
					_billet(f, Vector3(at + wide * 0.5, y + tall * 0.5, out), Vector3(wide, tall * 1.04, size.z), int(f.r01() * 4.0))
					at += wide + 0.004
				y += tall
		"logs":
			_logs(f, size)
		"rick":
			_rick_body(f, size)
			for q12 in 64:                                     # the eave's ends, and wisps out of the hay
				var g3 := TAU * (float(q12) + f.r01()) / 64.0
				var d2 := Vector3(cos(g3), 0, sin(g3))
				f.pole(d2 * (size.x - 0.04) + Vector3.UP * 1.14, d2 * (size.x + f.rr(0.0, 0.05)) + Vector3.UP * f.rr(0.94, 1.04), 0.014, 0.006, "straw", f.rr(0.75, 1.2), 3)
				if q12 % 2 == 0:
					var y3 := f.rr(0.25, 0.95)
					var r3 := 0.74 + y3 * 0.15
					f.pole(d2 * (r3 - 0.02) + Vector3.UP * y3, d2 * (r3 + f.rr(0.05, 0.12)) + Vector3.UP * (y3 - f.rr(0.02, 0.10)), 0.007, 0.003, "straw" if q12 % 4 == 0 else "crop", f.rr(0.8, 1.2), 3)
		"rings":
			f.lathe(PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.26, 0.012), Vector2(0.0, 0.014)]), 12, "straw", 0.95)
			for r: float in [0.09, 0.17, 0.23]:
				f.lathe(PackedVector2Array([Vector2(r, 0.014), Vector2(r - 0.008, 0.02), Vector2(r - 0.016, 0.014)]), 12, "hide", 0.9)
		"chips":
			for q0 in 9:
				f.box(Vector3(f.rr(-0.22, 0.22), 0.012, f.rr(-0.22, 0.22)), Vector3(f.rr(0.04, 0.09), 0.018, f.rr(0.02, 0.04)), "straw", f.rr(0.8, 1.15), Basis(Vector3.UP, f.r01() * PI))
		"litter", "hay":
			var thick := kind == "hay"
			if thick:
				f.lathe(PackedVector2Array([Vector2(0.30, 0.0), Vector2(0.27, 0.10), Vector2(0.15, 0.20), Vector2(0.0, 0.23)]), 9, "straw", 0.82, 0.8)
			for q1 in 34 if thick else 16:
				var g0 := f.r01() * TAU
				var d0 := f.rr(0.02, 0.30)
				var p0 := Vector3(cos(g0) * d0, (0.24 * (1.0 - d0 * d0 * 9.0) if thick else 0.0) + 0.012, sin(g0) * d0)
				var g1 := f.r01() * TAU
				f.pole(p0, p0 + Vector3(cos(g1) * 0.16, f.rr(-0.03, 0.06) if thick else 0.004, sin(g1) * 0.16), 0.006, 0.004, "straw" if f.r01() < 0.8 else "crop", f.rr(0.8, 1.25), 3)
		"ladder":
			for e0: float in [-0.17, 0.17]:
				f.pole(Vector3(e0, 0, 0), Vector3(e0 * 0.85, 1.95, 0), 0.026, 0.02, "timber")
			for q10 in 6:
				f.pole(Vector3(-0.17, 0.25 + 0.29 * q10, 0), Vector3(0.17, 0.25 + 0.29 * q10, 0), 0.014, 0.014, "deadwood", 1.05, 5)
		"stays":                                         # ropes down the thatch, a stone at each end
			for q11 in 6:
				var g2 := -0.35 - float(q11) * 0.49                 # none over the cut face
				var d1 := Vector3(cos(g2), 0, sin(g2))
				var at0 := d1 * 0.22 + Vector3.UP * size.y * 0.98
				var at1 := d1 * (size.x + 0.05) + Vector3.UP * 0.02
				var sag := at0.lerp(at1, 0.5) + d1 * 0.09
				f.pole(at0, sag, 0.012, 0.012, "rope", 1.0, 5)
				f.pole(sag, at1, 0.012, 0.012, "rope", 1.0, 5)
				f.pole(at1, at1 + Vector3.DOWN * 0.2, 0.012, 0.012, "rope", 1.0, 5)
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.03), Vector2(0.065, 0.1), Vector2(0.0, 0.14)]), 7, "stone", f.rr(0.85, 1.15), 0.8, Transform3D(Basis.IDENTITY, at1 + Vector3.DOWN * 0.33))
		"spade":
			f._spade({})
		"axe":
			f._axe({})
		"fork":
			f.pole(Vector3(0, 0.3, 0), Vector3(0, 1.45, 0), 0.016, 0.018, "deadwood")
			f.box(Vector3(0, 0.3, 0), Vector3(0.2, 0.025, 0.025), m)
			for e: float in [-0.09, 0.0, 0.09]:
				f.pole(Vector3(e, 0.3, 0), Vector3(e, 0.0, 0.03), 0.009, 0.004, m, 1.0, 4)
		"rake":
			f.pole(Vector3(0, 0.05, 0), Vector3(0, 1.6, 0), 0.015, 0.017, "deadwood")
			f.box(Vector3(0, 0.05, 0), Vector3(0.5, 0.035, 0.035), "timber")
			for q in 7:
				f.pole(Vector3(-0.21 + 0.07 * q, 0.05, 0), Vector3(-0.21 + 0.07 * q, 0.05, 0.09), 0.007, 0.005, "timber", 1.1, 4)
		"scythe":
			f.pole(Vector3(0, 0.1, 0), Vector3(0.05, 1.55, 0), 0.016, 0.019, "deadwood")
			f.pole(Vector3(0.03, 0.9, 0), Vector3(0.03, 0.9, 0.14), 0.012, 0.012, "timber")
			for q2 in 5:
				var t := float(q2) / 5.0
				f.box(Vector3(-0.07 - t * 0.5, 0.1 + sin(t * 2.6) * 0.07, 0.0), Vector3(0.13, 0.055 * (1.1 - t * 0.8), 0.006), m, 1.1, Basis(Vector3.BACK, 0.25 - t * 0.6))
		"peel":
			f.pole(Vector3(0, 0.0, 0), Vector3(0, 1.3, 0), 0.015, 0.015, "timber")
			f.box(Vector3(0, 1.45, 0), Vector3(0.24, 0.34, 0.016), "plank", 1.05, Basis.IDENTITY, 0.8)
		"crook":
			f.pole(Vector3.ZERO, Vector3(0, 1.45, 0), 0.016, 0.014, "timber")
			for q3 in 6:
				var a0 := PI - float(q3) * 0.6
				var a1 := PI - float(q3 + 1) * 0.6
				f.pole(Vector3(0.09 + cos(a0) * 0.09, 1.45 + sin(a0) * 0.1, 0), Vector3(0.09 + cos(a1) * 0.09, 1.45 + sin(a1) * 0.1, 0), 0.013, 0.012, "timber", 1.05, 5)
		"shears":
			for e2: float in [-1.0, 1.0]:
				f.blade(PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.02, 0.08), Vector2(0.0, 0.2)]), 0.006, m, Transform3D(Basis(Vector3.BACK, PI + e2 * 0.09), Vector3(e2 * 0.02, 0.0, 0.03)))
				f.pole(Vector3(e2 * 0.02, 0, 0.03), Vector3(e2 * 0.045, 0.12, 0.03), 0.006, 0.006, m, 0.9, 4)
			f.pole(Vector3(-0.045, 0.12, 0.03), Vector3(0.045, 0.12, 0.03), 0.007, 0.007, m, 0.9, 4)
		"saw":
			f.box(Vector3(0, 0, 0.03), Vector3(0.9, 0.11, 0.006), m, 1.05)
			for e3: float in [-1.0, 1.0]:
				f.pole(Vector3(e3 * 0.46, -0.08, 0.03), Vector3(e3 * 0.46, 0.18, 0.03), 0.015, 0.015, "timber")
			for q4 in 11:
				f.box(Vector3(-0.4 + 0.08 * q4, -0.065, 0.03), Vector3(0.05, 0.03, 0.005), m, 0.9, Basis.IDENTITY, 2.0)
		"coil":
			for ring in 3:
				var rad := 0.14 + 0.03 * float(ring)
				for q5 in 12:
					var b0 := TAU * float(q5) / 12.0
					var b1 := TAU * float(q5 + 1) / 12.0
					f.pole(Vector3(cos(b0) * rad, sin(b0) * rad, 0.03 + 0.02 * ring), Vector3(cos(b1) * rad, sin(b1) * rad, 0.03 + 0.02 * ring), 0.014, 0.014, "rope", 0.95 + 0.08 * f.r01(), 5)
		"bundle":
			var role := ["leaf", "crop", "accent", "moss"][int(f.r01() * 3.99)] as String
			f.pole(Vector3(0, 0.04, 0), Vector3(0, -0.1, 0), 0.018, 0.026, "straw")
			for q6 in 9:
				var g := TAU * float(q6) / 9.0
				f.pole(Vector3(0, -0.08, 0), Vector3(cos(g) * f.rr(0.04, 0.10), -f.rr(0.26, 0.40), sin(g) * f.rr(0.04, 0.10)), 0.012, 0.022, role, f.rr(0.8, 1.2), 4)
		"jar":
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.085, 0.08), Vector2(0.07, 0.16), Vector2(0.045, 0.19), Vector2(0.055, 0.21), Vector2(0.0, 0.21)]), 10, "stone2" if f.r01() < 0.5 else "hide", f.rr(0.85, 1.15))
			f.lathe(PackedVector2Array([Vector2(0.062, 0.205), Vector2(0.06, 0.225), Vector2(0.0, 0.235)]), 10, "canvas")
		"pail":
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.14, 0.27), Vector2(0.125, 0.27), Vector2(0.10, 0.05), Vector2(0.0, 0.05)]), 12, "plank")
			for y: float in [0.06, 0.2]:
				f.lathe(PackedVector2Array([Vector2(0.118 + y * 0.11, y), Vector2(0.124 + y * 0.11, y + 0.025)]), 12, m)
			for q7 in 6:
				var c0 := PI * float(q7) / 6.0
				var c1 := PI * float(q7 + 1) / 6.0
				f.pole(Vector3(cos(c0) * 0.135, 0.26 + sin(c0) * 0.13, 0), Vector3(cos(c1) * 0.135, 0.26 + sin(c1) * 0.13, 0), 0.005, 0.005, m, 0.9, 4)
		"pan":
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.17, 0.07), Vector2(0.15, 0.07), Vector2(0.12, 0.025), Vector2(0.0, 0.025)]), 12, "stone2")
			f.lathe(PackedVector2Array([Vector2(0.135, 0.045), Vector2(0.0, 0.046)]), 12, "water")
		"bone":
			f._long_bone(Vector3(-0.1, 0.03, 0), Vector3(0.1, 0.03, 0.02), "canvas")
		"loaf":
			f.lathe(PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.14, 0.04), Vector2(0.10, 0.10), Vector2(0.0, 0.12)]), 12, "hide", 1.15, 0.8)
			f.box(Vector3(0, 0.117, 0), Vector3(0.14, 0.008, 0.012), "straw", 1.1)
		"saddle":
			f.lathe(PackedVector2Array([Vector2(0.20, -0.02), Vector2(0.19, 0.05), Vector2(0.0, 0.07)]), 12, "hide", 1.0, 1.4)
			for e4: float in [-1.0, 1.0]:
				f.box(Vector3(e4 * 0.2, -0.16, 0), Vector3(0.025, 0.36, 0.34), "hide", 0.85, Basis(Vector3.BACK, -e4 * 0.12), 1.15)
				f.box(Vector3(0, 0.11, e4 * 0.22), Vector3(0.24, 0.14, 0.035), "hide", 0.72, Basis(Vector3.RIGHT, e4 * 0.35), 0.6)
				f.pole(Vector3(e4 * 0.215, -0.3, 0.05), Vector3(e4 * 0.215, -0.5, 0.05), 0.006, 0.006, "rope")
				f.box(Vector3(e4 * 0.215, -0.54, 0.05), Vector3(0.05, 0.03, 0.11), m)


## One billet along z: bark round its back, pale where it was split and at its ends. `cut`: 0 round, 1 halved, 2 and 3 quartered.
static func _billet(f: PoiFine, mid: Vector3, size: Vector3, cut: int) -> void:
	var line: Array[Vector2] = []
	var bark: Array[bool] = []
	match cut:
		0:
			for q in 7:
				line.append(Vector2.from_angle(TAU * float(q) / 7.0) * 0.5)
				bark.append(true)
		1:
			for q in 5:
				line.append(Vector2(0.0, -0.45) + Vector2.from_angle(PI * float(q) / 4.0) * Vector2(0.5, 0.95))
				bark.append(q < 4)
		_:
			var s := 1.0 if cut == 2 else -1.0
			for q in 4:
				line.append(Vector2(-0.48, -0.48) + Vector2.from_angle(PI * 0.5 * float(q) / 3.0) * 0.96)
				bark.append(q < 3)
			line.append(Vector2(-0.48, -0.48))
			bark.append(false)
			for q in line.size():
				line[q].x *= s
	var tone := f.rr(0.85, 1.15)
	var rind := "bark" if f.r01() < 0.7 else "timber"
	var half := size.z * 0.5
	var n := line.size()
	for q in n:
		var a := Vector3(line[q].x * size.x, line[q].y * size.y, 0.0) + mid
		var b := Vector3(line[(q + 1) % n].x * size.x, line[(q + 1) % n].y * size.y, 0.0) + mid
		var role := rind if bark[q] else "plank"
		var up := Vector3(0, 0, half)
		var ca := f.shade(role, a, tone)
		var cb := f.shade(role, b, tone * 0.92)
		f.tri(a - up, b - up, a + up, mid, ca, cb, ca, f._uv(role))
		f.tri(b - up, b + up, a + up, mid, cb, cb, ca, f._uv(role))
		for e: float in [-1.0, 1.0]:
			var core := f.shade("straw", mid, tone * 0.78)
			var rim := f.shade("straw", a, tone * 0.95)
			f.tri(mid + up * e, a + up * e, b + up * e, mid, core, rim, rim, f._uv("straw"))


## The rick itself: hay settled in loads, over it the thatch, steeper toward the top, each course standing a hand proud of the next.
## size: [its eave's radius, how high the thatch is, how far it has slipped].
static func _rick_body(f: PoiFine, size: Vector3) -> void:
	var loads := PackedVector2Array([Vector2(0.0, 0.1), Vector2(0.72, 0.1)])
	for q in 5:
		loads.append(Vector2(0.77 + 0.035 * float(q), 0.2 + 0.2 * float(q)))
		loads.append(Vector2(0.74 + 0.035 * float(q), 0.28 + 0.2 * float(q)))
	loads.append(Vector2(0.86, 1.2))
	var key := f.key
	f.lathe(loads, 22, "straw", 0.72, 1.0, Transform3D.IDENTITY, func(u: float, v: float) -> float: return 0.82 + 0.36 * VoxelVolume.hash3(key, int(u * 22.0), int(v * 12.0)))
	var lean := Transform3D(Basis(Vector3.BACK, size.z), Vector3.ZERO)
	for q in 3:
		var t0 := float(q) / 3.0
		var t1 := float(q + 1) / 3.0
		var r0 := lerpf(size.x, 0.16, pow(t0, 0.85))
		var r1 := lerpf(size.x, 0.16, pow(t1, 0.85))
		var y0 := 1.1 + size.y * t0 - (0.05 if q > 0 else 0.0)
		var y1 := 1.1 + size.y * t1
		var tone := [0.98, 0.84, 1.06][q] as float
		f.lathe(PackedVector2Array([Vector2(r0 - 0.16, y0 + 0.02), Vector2(r0 + 0.03, y0), Vector2(r0 + 0.03, y0 + 0.07), Vector2(lerpf(r0, r1, 0.5) + 0.05, lerpf(y0, y1, 0.5)), Vector2(r1, y1)]), 26, "straw", tone, 1.0, lean,
			func(u: float, _v: float) -> float: return 0.80 + 0.40 * VoxelVolume.hash3(key + q, int(u * 26.0), 7))
	f.pole(lean * Vector3(0, 1.0 + size.y, 0), lean * Vector3(0, 1.45 + size.y, 0), 0.035, 0.028, "timber")
	f.lathe(PackedVector2Array([Vector2(0.17, 1.02 + size.y), Vector2(0.10, 1.2 + size.y), Vector2(0.03, 1.24 + size.y)]), 10, "straw", 0.9, 1.0, lean)


## Trunks laid up in a heap along x: no two as long or as thick, the saw's pale cut and its rings at either end, a stub where a bough was.
static func _logs(f: PoiFine, size: Vector3) -> void:
	for r in int(size.y):
		var n := int(size.y) - r + 1
		for s in n:
			var z := (float(s) - float(n - 1) * 0.5) * 0.4
			var y := 0.2 + float(r) * 0.345
			var a := Vector3(-size.x * 0.5 + f.rr(-0.02, 0.16), y, z + f.rr(-0.02, 0.02))
			var b := Vector3(size.x * 0.5 + f.rr(-0.16, 0.02), y, z + f.rr(-0.02, 0.02))
			var ra := f.rr(0.165, 0.205)
			var rb := ra * f.rr(0.82, 0.98)
			f.pole(a, b, ra, rb, "bark" if f.r01() < 0.75 else "timber", f.rr(0.8, 1.25), 9)
			if f.coarse:
				continue
			for e: float in [-1.0, 1.0]:
				var at := Transform3D(Basis(Vector3.BACK, -e * PI * 0.5), a if e < 0.0 else b)
				var rad := (ra if e < 0.0 else rb) * 0.93
				var tone := f.rr(0.85, 1.1)
				f.lathe(PackedVector2Array([Vector2(rad, 0.0), Vector2(rad * 0.97, 0.006), Vector2(rad * 0.66, 0.008)]), 9, "straw", tone, 1.0, at)
				f.lathe(PackedVector2Array([Vector2(rad * 0.66, 0.008), Vector2(rad * 0.34, 0.011)]), 9, "plank", tone * 1.25, 1.0, at)
				f.lathe(PackedVector2Array([Vector2(rad * 0.34, 0.011), Vector2(0.0, 0.013)]), 9, "straw", tone * 0.9, 1.0, at)
			if f.r01() < 0.4:
				var on := a.lerp(b, f.rr(0.2, 0.8))
				f.pole(on, on + Vector3(0.05, 0.16, 0.16 * (1.0 if f.r01() < 0.5 else -1.0)), 0.045, 0.035, "bark", 0.9, 5)
