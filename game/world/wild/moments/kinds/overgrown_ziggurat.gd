extends PlaceMoment
## The overgrown ziggurat: the forest's knot. Beside the steps leans a great stone face, and seven roots lie across it, over and under one
## another, each of another colour, each coming out of the ground in a half round where one can take hold of it. Pull the one that no other
## lies over, and it runs back into the ground like a cat's tail; pull another, and they all draw tight, and the last one he had off comes back.
## When one is left he may pull that too, or let it be. Who lies over whom is reckoned from where they cross (`crosses`) and the tale's order.
## Kept: `met`, `taken` (the roots that are off, in order, a digit each, one more than their number), `fails`.

const Room := preload("res://world/wild/moments/moment_room.gd")
const R := 4.4
const N := 7
const LEAN := 0.2
const BASE_Z := -2.1                      # where the stone stands, and how far out the roots come from the ground
const FEET_M := 3.95
const EXITS: Array[Vector2] = [Vector2(-1.45, 1.5), Vector2(-1.4, 2.5), Vector2(-0.95, 3.45), Vector2(0.0, 3.8), Vector2(0.95, 3.45), Vector2(1.4, 2.5), Vector2(1.45, 1.5)]
const ROLES: Array[String] = ["bone", "char", "blood", "leaf", "straw", "plank", "deadwood"]
const TONES: Array[float] = [1.9, 0.7, 3.4, 3.6, 1.35, 2.1, 2.3]
const FACE_ROWS := 26

var mid_ := Vector3.INF
var _foot: Array[Vector3] = []
var _paths: Array = []                    # root -> its line from the ground over the stone, from its foot, in the stone's own metres
var _front := Vector3.ZERO
var _by := -1                             # the root he stands at
var _goes: Dictionary = {}                # root -> since when it runs into the ground (or, less than 0, out of it)
var _tight := -9.0
var _floor := INF


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, R)
		_foot.clear()
		for i in N:
			var q := _foot_at(i)
			_foot.append(pt(q.x, q.y))
		_front = pt(0.0, -0.35)
		_paths = lines(exits(), order(), tale)
	_by = -1
	_goes = {}
	_tight = -9.0
	_lay()


func pt(x: float, z: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, z), yaw)
	return foot(mid_ + Vector3(q.x, 0.0, q.y))


static func _foot_at(i: int) -> Vector2:
	var a := lerpf(-1.54, 1.54, float(i) / float(N - 1))
	return Vector2(sin(a) * FEET_M, BASE_Z + 0.5 + cos(a) * FEET_M)


# ------------------------------------------------------------------ the knot

func exits() -> Array:                    # root -> which of EXITS it goes over the stone's edge by
	return tale_row().get("exits", doc["exits"])


func order() -> Array:                    # from the topmost to the lowest
	return tale_row().get("order", doc["order"])


static func _in(i: int) -> Vector2:       # where it comes up on to the stone
	return Vector2(-1.2 + 0.4 * float(i), 0.0)


## Where two of them cross on the stone, INF where they do not.
static func crosses(i: int, j: int, go: Array) -> Vector2:
	var p: Variant = Geometry2D.segment_intersects_segment(_in(i), EXITS[int(go[i])], _in(j), EXITS[int(go[j])])
	return p if p != null else Vector2.INF


## Those of `left` that lie over root i.
static func over_it(i: int, left: Array, go: Array, lie: Array) -> Array[int]:
	var out: Array[int] = []
	for j: int in left:
		if j != i and crosses(i, j, go).is_finite() and _rank(lie, j) < _rank(lie, i):
			out.append(j)
	return out


static func _rank(lie: Array, i: int) -> int:
	for k in lie.size():                                     # (out of the file they are floats, and find would not know them)
		if int(lie[k]) == i:
			return k
	return 99


## The ways out of it: at every step which are free, until none is left; [] when it cannot be undone.
static func undone(go: Array, over_of: Callable) -> Array:
	var left: Array = range(N)
	var out: Array = []
	while not left.is_empty():
		var free: Array = left.filter(func(i: int) -> bool: return (over_of.call(i, left, go) as Array).is_empty())
		if free.is_empty():
			return []
		out.append(free)
		left.erase(free[0])
	return out


func taken() -> Array[int]:
	var out: Array[int] = []
	var s := str(num("taken"))
	for k in s.length():
		if s[k] != "0":
			out.append(int(s[k]) - 1)
	return out


func left_() -> Array:
	var off := taken()
	return range(N).filter(func(i: int) -> bool: return not off.has(i))


func free_() -> Array:
	return left_().filter(func(i: int) -> bool: return over_it(i, left_(), exits(), order()).is_empty())


# ------------------------------------------------------------------ their lines

## A point of the stone: u across, v up it, `off` out of it; in metres from the middle of the place, its front +z.
static func _on(u: float, v: float, off: float) -> Vector3:
	return Vector3(u, 0.0, BASE_Z) + Vector3(0.0, cos(LEAN), -sin(LEAN)) * v + Vector3(0.0, sin(LEAN), cos(LEAN)) * off


static func _thick(t: float) -> float:
	return lerpf(0.1, 0.07, t)


## Each root's line: along the ground to the stone, and over it; wherever it crosses another it arches over that one, a good hand's breadth.
static func lines(go: Array, lie: Array, which: int) -> Array:
	var offs: Array = []                                     # root -> how far out of the stone it lies, a number for each of FACE_ROWS points
	offs.resize(N)
	for k in range(N - 1, -1, -1):                           # the lowest first
		var i := int(lie[k])
		var a := _in(i)
		var b := EXITS[int(go[i])]
		var l := a.distance_to(b)
		var at: Array[float] = []
		for s in FACE_ROWS:
			var t := float(s) / float(FACE_ROWS - 1)
			var q := a.lerp(b, t)
			var on := 0.0
			for d: Vector2 in [Vector2.ZERO, Vector2(0.12, 0.0), Vector2(-0.12, 0.0), Vector2(0.0, 0.12), Vector2(0.0, -0.12)]:
				on = maxf(on, relief(q.x + d.x, q.y + d.y, which, false) * 0.9)
			at.append(on + 0.06)
		for j in N:
			if _rank(lie, j) <= k:
				continue
			var x := crosses(i, j, go)
			if not x.is_finite():
				continue
			var tj := _in(j).distance_to(x) / _in(j).distance_to(EXITS[int(go[j])])
			var low: Array = offs[j]
			var need := float(low[clampi(roundi(tj * float(FACE_ROWS - 1)), 0, FACE_ROWS - 1)]) + 0.26
			var ti := a.distance_to(x) / l
			for s in FACE_ROWS:
				var d := (float(s) / float(FACE_ROWS - 1) - ti) * l
				at[s] = maxf(at[s], lerpf(at[s], need, exp(-d * d / 0.055)))
		offs[i] = at
	var out: Array = []
	for i in N:
		var f := _foot_at(i)
		var p: Array[Vector3] = []
		var a := _in(i)
		var b := EXITS[int(go[i])]
		var start := _on(a.x, 0.0, float((offs[i] as Array)[0]))
		p.append(Vector3(f.x, -0.25, f.y))                   # out of the ground, a loop one can take hold of
		var into := (Vector2(start.x, start.z) - f).normalized()
		p.append(Vector3(f.x, 0.16, f.y) + Vector3(into.x, 0.0, into.y) * 0.05)
		p.append(Vector3(f.x, 0.34, f.y) + Vector3(into.x, 0.0, into.y) * 0.24)
		p.append(Vector3(f.x, 0.2, f.y) + Vector3(into.x, 0.0, into.y) * 0.5)
		for s in range(1, 7):
			var t := 0.14 + 0.13 * float(s)
			var g := f.lerp(Vector2(start.x, start.z), t) + into.orthogonal() * 0.09 * sin(t * 11.0 + float(i) * 2.0)
			p.append(Vector3(g.x, 0.1 + 0.05 * absf(sin(t * 8.0 + float(i))), g.y))
		for s in FACE_ROWS:
			var t := float(s) / float(FACE_ROWS - 1)
			var q := a.lerp(b, t) + (b - a).normalized().orthogonal() * 0.03 * sin(t * 10.0 + float(i) * 1.7)
			var at := _on(q.x, q.y, float((offs[i] as Array)[s]))
			at.y = maxf(at.y, 0.1)
			p.append(at)
		var on := (b - Vector2(0.0, 1.9)).normalized()       # over the edge, and behind it
		p.append(_on(b.x + on.x * 0.14, b.y + on.y * 0.12, -0.12))
		p.append(_on(b.x + on.x * 0.06, b.y + on.y * 0.05, -0.45))
		out.append(p)
	return out


# ------------------------------------------------------------------ the stone

static func _ridge(p: Vector2, p0: Vector2, p1: Vector2, wide: float) -> float:
	var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, p0, p1)) / wide
	return 0.0 if d >= 1.0 else (1.0 - d * d) * (1.0 - d * d)


## How far the mason let the stone stand out at (u, v): which 0 the king, 1 the calendar, 2 the gardener.
static func relief(u: float, v: float, which: int, awake: bool) -> float:
	if which == 1:
		return _wheel(u, v)
	var p := Vector2(absf(u), v)
	var d := pow(u / 1.0, 2.0) + pow((v - 1.65) / 1.45, 2.0)
	var out := 0.34 * sqrt(maxf(1.0 - d, 0.0))
	out += 0.19 * _ridge(p, Vector2(0.0, 2.2), Vector2(0.0, 1.5), 0.17) * (0.5 + 0.5 * clampf((2.3 - v) * 1.2, 0.0, 1.0))      # the nose
	out += 0.12 * _ridge(p, Vector2(0.0, 1.45), Vector2(0.13, 1.43), 0.13)
	out += 0.12 * _ridge(p, Vector2(0.14, 2.42), Vector2(0.66, 2.36), 0.13)                                 # brows
	out -= 0.13 * _ridge(p, Vector2(0.24, 2.13), Vector2(0.56, 2.11), 0.24)                                 # the hollows, and what lies in them
	if awake:
		out += 0.15 * _ridge(p, Vector2(0.3, 2.13), Vector2(0.5, 2.12), 0.15)
		out -= 0.12 * _ridge(p, Vector2(0.4, 2.13), Vector2(0.4, 2.13), 0.075)
		out += 0.05 * _ridge(p, Vector2(0.2, 2.27), Vector2(0.6, 2.25), 0.05)
		out += 0.05 * _ridge(p, Vector2(0.22, 1.99), Vector2(0.58, 1.98), 0.05)
	else:
		out += 0.16 * _ridge(p, Vector2(0.26, 2.13), Vector2(0.54, 2.11), 0.17)
		out -= 0.07 * _ridge(p, Vector2(0.18, 2.06), Vector2(0.4, 2.02), 0.035)
		out -= 0.07 * _ridge(p, Vector2(0.4, 2.02), Vector2(0.62, 2.06), 0.035)
	out += 0.07 * _ridge(p, Vector2(0.5, 1.5), Vector2(0.55, 1.62), 0.32)                                    # cheeks
	out += 0.1 * _ridge(p, Vector2(0.0, 1.17), Vector2(0.27, 1.12), 0.085)                                   # a broad mouth
	out += 0.1 * _ridge(p, Vector2(0.0, 0.99), Vector2(0.22, 1.01), 0.095)
	out -= 0.07 * _ridge(p, Vector2(0.0, 1.085), Vector2(0.33, 1.1 if which == 0 else 1.13), 0.035)
	out += 0.09 * _ridge(p, Vector2(0.0, 0.6), Vector2(0.14, 0.62), 0.2)                                      # the chin
	out += 0.2 * _ridge(p, Vector2(1.06, 2.25), Vector2(1.08, 1.75), 0.14)                                    # ears, with plugs in them
	out += 0.24 * _ridge(p, Vector2(1.08, 1.45), Vector2(1.08, 1.45), 0.2)
	out -= 0.14 * _ridge(p, Vector2(1.08, 1.45), Vector2(1.08, 1.45), 0.08)
	if v > 2.55:
		out += 0.17 * _ridge(p, Vector2(0.0, 2.72), Vector2(1.05, 2.66), 0.13)
		if v > 2.78:
			out += 0.12
			if which == 0:                                   # a crown of plumes, a jewel in it
				out += 0.06 * absf(sin(u * 9.0 / (0.55 + (v - 2.5) * 0.55)))
				out += 0.14 * _ridge(p, Vector2(0.0, 3.05), Vector2(0.0, 3.05), 0.2)
			else:                                            # leaves, laid like shingles
				out += 0.09 * absf(sin(u * 6.0 + (PI * 0.5 if int((v - 2.78) / 0.24) % 2 == 0 else 0.0))) * (1.0 - fposmod((v - 2.78) / 0.24, 1.0) * 0.7)
		elif int((u + 2.0) / 0.2) % 2 == 0:
			out += 0.04 * clampf(1.0 - absf(v - 2.71) * 16.0, 0.0, 1.0)
	if v < 0.45:                                             # the collar
		out += 0.1 * clampf((0.45 - v) * 6.0, 0.0, 1.0) * (0.55 + 0.45 * absf(sin(u * 11.0)))
	return out


## A wheel of days: rings in rings, and in each ring one little stone after another; in the middle the sun puts out its tongue.
static func _wheel(u: float, v: float) -> float:
	var q := Vector2(u, v - 2.0)
	var r := q.length()
	var a := q.angle()
	var out := 0.1
	if r < 1.27:
		out = 0.2
		for ring: Array in [[1.16, 0.085, 30.0], [0.9, 0.11, 20.0], [0.62, 0.1, 13.0]]:
			var on := clampf(1.0 - absf(r - float(ring[0])) / float(ring[1]), 0.0, 1.0)
			var cell := fposmod(a / TAU * float(ring[2]), 1.0)
			out += 0.11 * clampf(on * 3.0, 0.0, 1.0) * (1.0 if cell > 0.16 else 0.0)
			if on > 0.35 and cell > 0.34 and cell < 0.82:      # a sign in each
				out -= 0.05 if fposmod(sin(floorf(a / TAU * float(ring[2])) * 7.3 + floorf(cell * 4.0) * 3.1 + floorf(r * 22.0) * 5.7) * 43.0, 1.0) > 0.5 else 0.0
		if r < 0.46:
			out += 0.16 * sqrt(maxf(1.0 - pow(r / 0.46, 2.0), 0.0))
			var p := Vector2(absf(q.x), q.y)
			out -= 0.08 * _ridge(p, Vector2(0.15, 0.1), Vector2(0.17, 0.1), 0.075)
			out += 0.08 * _ridge(p, Vector2(0.0, 0.1), Vector2(0.0, -0.04), 0.06)
			out -= 0.08 * _ridge(p, Vector2(0.0, -0.14), Vector2(0.14, -0.12), 0.06)
			out += 0.1 * _ridge(p, Vector2(0.0, -0.16), Vector2(0.0, -0.3), 0.07)
	elif v < 0.62 and v > 0.1 and absf(u) < 1.15:            # and under it, where there was still room, in a smaller hand
		var row := fposmod((v - 0.1) / 0.17, 1.0)
		var cell := fposmod((u + 1.15) / 0.11, 1.0)
		out += 0.05 if row > 0.25 and cell > 0.3 and fposmod(sin(floorf((u + 1.15) / 0.11) * 5.1 + floorf((v - 0.1) / 0.17) * 9.7) * 91.0, 1.0) > 0.12 else 0.0
	return out


static func _wide(v: float) -> float:
	return 1.3 if v < 2.5 else 1.3 * sqrt(maxf(1.0 - pow((v - 2.5) / 1.32, 2.0), 0.0))


static func _draw_face(f: PoiFine, more: Dictionary) -> void:
	var which := int(more["which"])
	var awake := bool(more["awake"])
	var bare := float(more["bare"])
	var rows := 24 if f.coarse else 84
	var cols := 16 if f.coarse else 60
	var uv := f._uv("stone")
	var was := PackedVector3Array()
	var was_c := PackedColorArray()
	for y in rows + 1:
		var v := lerpf(-0.35, 3.815, float(y) / float(rows))
		var now := PackedVector3Array()
		var now_c := PackedColorArray()
		for x in cols + 3:
			var s := clampf((float(x) - 1.0) / float(cols), 0.0, 1.0) * 2.0 - 1.0
			var back := x == 0 or x == cols + 2
			var u := s * _wide(v)
			var out := relief(u, v, which, awake) + 0.05
			var worn := VoxelVolume.value_noise(u * 5.0 + 20.0, v * 5.0 + 9.0, f.key)
			now.append(_on(u, v, -0.5 if back else out + 0.03 * (worn - 0.5)))
			var edge := relief(u, v + 0.03, which, awake) - relief(u, v - 0.03, which, awake)       # light from above, drawn in, so that it reads in the shade as well
			var tone := f.shade("stone", now[-1], clampf(0.95 + out * 0.9 - edge * 2.0, 0.5, 1.9))
			var green := VoxelVolume.value_noise(u * 2.1 + 3.0, v * 2.1 + 31.0, f.key + 7)
			if green > 0.62 + bare * 0.2 and not back:
				tone = tone.lerp(f.shade("leaf", now[-1], 0.75), 0.6)
			now_c.append(tone)
		if y > 0:
			for x in cols + 2:
				var mid := (was[x] + now[x + 1]) * 0.5
				var core := _on(0.0, 1.8, -1.6)
				f.tri(was[x], was[x + 1], now[x], core if x == 0 or x == cols + 1 else mid - Vector3(0.0, sin(LEAN), cos(LEAN)), was_c[x], was_c[x + 1], now_c[x], uv)
				f.tri(was[x + 1], now[x + 1], now[x], core if x == 0 or x == cols + 1 else mid - Vector3(0.0, sin(LEAN), cos(LEAN)), was_c[x + 1], now_c[x + 1], now_c[x], uv)
		was = now
		was_c = now_c
	f.box(_on(0.0, 1.1, -0.47), Vector3(2.5, 2.9, 0.06), "stone", 0.55, Basis(Vector3.RIGHT, -LEAN))
	f.box(_on(0.0, 2.9, -0.47), Vector3(1.9, 1.5, 0.06), "stone", 0.55, Basis(Vector3.RIGHT, -LEAN), 0.5)
	for q in 9:                                              # what it stands among
		f.box(Vector3(-1.9 + 0.47 * float(q), 0.05, BASE_Z - 0.25 + 0.35 * sin(float(q) * 2.3)), Vector3(0.45, 0.3, 0.35), "rubble", 0.85 + 0.1 * float(q % 3), Basis(Vector3.UP, float(q)) * Basis(Vector3.BACK, 0.2 * sin(float(q))), 0.75)


## A root along its line, knotty, with a few hairs; its foot at the thing's origin.
static func _draw_root(f: PoiFine, more: Dictionary) -> void:
	var line: Array[Vector3] = more["line"]
	var i := int(more["i"])
	var tone := TONES[i] * (1.6 if bool(more["lit"]) else 1.0)
	var fat := 1.12 if bool(more["lit"]) else 1.0
	var n := line.size()
	f.skin((n - 1) * (1 if f.coarse else 2), 5 if f.coarse else 8, ROLES[i], func(t: float, a: float) -> Vector3:
		var at := t * float(n - 1)
		var k := mini(int(at), n - 2)
		var p0 := line[maxi(k - 1, 0)]
		var p3 := line[mini(k + 2, n - 1)]
		var p := line[k].cubic_interpolate(line[k + 1], p0, p3, at - float(k))
		var on := (line[k + 1] - line[k]).normalized()
		var side := on.cross(Vector3(0.0, 0.31, 0.95)).normalized()
		var r := _thick(t) * fat * (1.0 + 0.17 * sin(t * 61.0 + float(i) * 2.0) * sin(a + t * 17.0))
		return p + (side * cos(a) + side.cross(on) * sin(a)) * r,
		func(t: float, a: float) -> float: return tone * (0.9 + 0.16 * sin(a * 3.0 + t * 30.0)))
	if f.coarse:
		return
	for q in 7:
		var k := 5 + q * 4
		var p := line[k]
		f.pole(p, p + Vector3(0.13 * sin(float(q) * 2.7), -0.07, 0.07), 0.017, 0.004, ROLES[i], tone * 0.9, 4)
	for q in 6:                                              # the earth it comes out of
		var a := TAU * float(q) / 6.0
		f.box(line[0] + Vector3(cos(a) * 0.17, 0.27, sin(a) * 0.17), Vector3(0.16, 0.12, 0.14), "soil", 0.85 + 0.1 * float(q % 2), Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.4), 0.7)


func _lay() -> void:
	var over_ := ended() != 0
	var free := over_ and String(end_row()["id"]) == "free"
	var which := tale
	carved("face", mid_, yaw, Vector2(2.4, 3.6), 4.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "face", Vector3.ZERO, Basis.IDENTITY, {"which": which, "awake": free, "bare": 1.0 if over_ else 0.0, "draw": _draw_face, "stops": [[Vector3(0.0, 1.4, BASE_Z - 0.2), Vector3(2.5, 3.0, 0.9)]]}), true, hash([which, free, over_]))
	var off := taken()
	var last: int = left_()[0] if off.size() == N - 1 else int(order()[-1])
	for i in N:
		var there := not off.has(i) and not free and not (over_ and i != last)
		if there:
			_root(i)
		else:
			gone("root%d" % i)
			gone("lit%d" % i)
	gone("at_it")
	if free:
		lamp("looks", mid_ + Basis(Vector3.UP, yaw) * (_on(0.0, 2.2, 1.0)), "lamp", 0.7, 2.6)


func _root(i: int) -> void:
	var from: Vector3 = (_paths[i] as Array)[0]
	var line: Array[Vector3] = []
	for p: Vector3 in _paths[i]:
		line.append(p - Vector3(from.x, 0.0, from.z))
	var at_ := mid_ + Basis(Vector3.UP, yaw) * Vector3(from.x, 0.0, from.z)
	for lit: bool in [false, true]:
		var n := carved("lit%d" % i if lit else "root%d" % i, at_, yaw, Vector2(4.6, 5.2), 4.8, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "root", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "line": line, "i": i, "lit": lit, "draw": _draw_root}), false, i)
		n.visible = not lit


# ------------------------------------------------------------------ he pulls

func name_of(i: int) -> String:
	return String((doc["names"] as Array)[i])


func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": _front, "text": word("look"), "reach": 1.4}]
	var l: Array = []
	var here := left_()
	for i: int in here:
		if not _goes.has(i):
			l.append({"key": "pull%d" % i, "at": _foot[i], "text": word("pull" if here.size() > 1 else "pull_last", {"a": name_of(i)}), "reach": 1.0})
	if here.size() == 1:
		l.append({"key": "let", "at": _front, "text": word("let"), "reach": 1.2})
	return l


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"let":
			end("left")
		_:
			_pull(int(key.trim_prefix("pull")))


func _pull(i: int) -> void:
	var over_ := over_it(i, left_(), exits(), order())
	if over_.is_empty():
		put("taken", int(str(num("taken")) + str(i + 1)) if num("taken") != 0 else i + 1)
		_goes[i] = time
		sound("pl_rope_%d" % (1 + i % 2), _foot[i], 3.0)
		sound("pl_bough_%d" % (1 + i % 3), mid_ + Vector3(0.0, 1.5, 0.0), 0.0)
		match left_().size():
			0: end("free")
			1: say("one_left")
			_: 
				var big := name_of(i).left(1).to_upper() + name_of(i).substr(1)
				match taken().size() % 3:
					0: say("off0", {"a": big})
					1: say("off1", {"a": big})
					_: say("off2", {"a": big})
		return
	put("fails", num("fails") + 1)
	_tight = time
	sound("pl_timber_groan_%d" % (1 + num("fails") % 3), mid_, 2.0)
	var off := taken()
	if off.is_empty():
		say("tight" if num("fails") < 2 else "hint", {"a": name_of(i), "b": name_of(over_[0])})
		return
	var back: int = off.pop_back()                           # the last one is not going to miss this
	var s := ""
	for k in off:
		s += str(k + 1)
	put("taken", int(s) if s != "" else 0)
	_root(back)
	_goes[back] = -time
	say("tight_back" if num("fails") < 2 else "hint_back", {"a": name_of(i), "b": name_of(over_[0]), "c": name_of(back)})


func near(_dt: float, p: Vector3) -> void:
	for i: int in _goes.keys():                              # into the ground like a cat's tail; or out again
		var t := clampf((time - absf(float(_goes[i]))) / 0.9, 0.0, 1.0)
		var n := get_thing("root%d" % i)
		if n == null:
			_goes.erase(i)
			continue
		var k := 1.0 - t * t if float(_goes[i]) >= 0.0 else sin(t * PI * 0.5)
		n.scale = Vector3.ONE * maxf(k, 0.01)
		if t >= 1.0:
			if float(_goes[i]) >= 0.0:
				gone("root%d" % i)
				gone("lit%d" % i)
			_goes.erase(i)
	if ended() != 0 or num("met") == 0:
		return
	if time - _tight < 0.7:                                  # all of them draw tighter
		for i: int in left_():
			var n := get_thing("root%d" % i)
			if n != null and not _goes.has(i):
				n.scale = Vector3(1.0, 1.0, 1.0) * (1.0 - 0.025 * absf(sin((time - _tight) * 14.0)) * (1.0 - (time - _tight) / 0.7))
	var by := -1
	for i: int in left_():
		if flat(p, _foot[i]) < 1.05 and not _goes.has(i):
			by = i
			break
	if by != _by or by >= 0 and has_thing("lit%d" % by) and not get_thing("lit%d" % by).visible:
		for i in N:
			if has_thing("lit%d" % i):
				get_thing("lit%d" % i).visible = i == by
				get_thing("root%d" % i).visible = i != by
		_by = by
		if by < 0:
			gone("at_it")
		else:
			lamp("at_it", _foot[by] + Vector3(0.0, 0.8, 0.0), "lamp", 0.8, 2.2)
