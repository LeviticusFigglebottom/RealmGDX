extends PlaceMoment
## The lava tube: lead it home. From a crack beside the tube creeps a rill of fire, a hand wide, down a bed of ash that forks five times. At every
## fork lies a stone in the mouth of one arm, and the fire takes the other; he rolls them across, as often as he likes, until it has come.
## One end of the beds is where it is wanted, and one is a second good place; the rest are a pity. Where it ends wrong it cools, and a fresh one comes.
## Kept: `met`, `fails`, `paid` (the cabbages), `s1`..`s5` (which arm the stone lies in, one more than its number; 0: as it lay), `way` (the arms it took at the end).
## A load in the middle: the stones lie as he laid them, and the fire comes anew.

const Room := preload("res://world/wild/moments/moment_room.gd")
const Board := preload("res://world/wild/moments/moment_board.gd")
const R := 5.4
## The crack (0), the forks (1 to 5) and the ends (10 to 14), x and toward the front, metres.
const AT := {0: Vector2(0.0, -4.9), 1: Vector2(0.0, -3.2), 2: Vector2(-2.3, -1.3), 3: Vector2(2.3, -1.3), 4: Vector2(0.0, 0.6), 5: Vector2(3.9, 0.9),
	10: Vector2(-4.5, 0.9), 11: Vector2(-1.7, 3.4), 12: Vector2(1.0, 3.6), 13: Vector2(3.1, 3.5), 14: Vector2(5.2, 2.9)}
const ARMS := {1: [2, 3], 2: [10, 4], 3: [4, 5], 4: [11, 12], 5: [13, 14]}
const STEP_M := 0.2
const BEADS := 62

enum {QUIET, COMES, RUNS, COLD, DONE}

var mode := QUIET
var mid_ := Vector3.INF
var began := 0.0
var _lines: Dictionary = {}               # [from, to] as from * 100 + to -> its points on the ground, STEP_M apart
var _run: Array[Vector3] = []             # the way the fire has taken, as far as it is decided
var _taken: Array[int] = []               # the forks and the end it goes by
var _head := 0.0
var _shown := 0
var _rolls: Dictionary = {}               # stone -> where it rolls to
var _spot: Dictionary = {}
var _talk_at := Vector3.ZERO
var _floor := INF
var _rider: Dictionary = {}


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, R)
		_lines.clear()
		_line(0, 1)
		for n: int in ARMS:
			_spot[n] = pt((AT[n] as Vector2).x, (AT[n] as Vector2).y)
			for to: int in ARMS[n]:
				_line(n, to)
		_talk_at = pt(-2.3, -3.9)
	mode = QUIET if num("met") == 0 or ended() != 0 else COMES
	began = time
	_rolls = {}
	_clear_run()
	_lay()


func pt(x: float, z: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, z), yaw)
	return foot(mid_ + Vector3(q.x, 0.0, q.y))


## A bed bows a little: no water ever ran straight, and nor does this.
func _line(a: int, b: int) -> void:
	var p: Vector2 = AT[a]
	var q: Vector2 = AT[b]
	var bow := (q - p).orthogonal() * (0.16 if (a * 3 + b) % 2 == 0 else -0.16)
	var n := maxi(int(p.distance_to(q) * 1.04 / STEP_M), 2)
	var l: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / float(n)
		var on := p.lerp(q, t) + bow * 4.0 * t * (1.0 - t) * (0.5 + 0.5 * sin(t * 5.0))
		var w := PoiBody.turn(on, yaw)
		var at_ := mid_ + Vector3(w.x, 0.0, w.y)
		l.append(Vector3(at_.x, PlaceMoments.ground(lv, at_), at_.z))
	_lines[a * 100 + b] = l


# ------------------------------------------------------------------ the forks

## Which arm the stone of fork n lies in, 0 or 1.
func stone(n: int) -> int:
	var k := num("s%d" % n)
	return k - 1 if k > 0 else int((tale_row().get("stones", doc["stones"]) as Array)[n - 1])


func stones() -> Array:
	return [stone(1), stone(2), stone(3), stone(4), stone(5)]


## Where it ends with the stones lying so: the forks it comes by, and the end.
static func flows(lie: Array) -> Array[int]:
	var out: Array[int] = [1]
	while out[-1] < 10:
		out.append(int((ARMS[out[-1]] as Array)[1 - int(lie[out[-1] - 1])]))
	return out


## What lies at an end: home, pond, or one of those that are a pity.
func what(leaf: int) -> String:
	return String((tale_row().get("ends_at", doc["ends_at"]) as Array)[leaf - 10])


func leaf_of(kind_: String) -> int:
	return 10 + (tale_row().get("ends_at", doc["ends_at"]) as Array).find(kind_)


## The stones that have to be rolled, the fewest, so that it comes to that end; [] when it does so already or never can.
static func plan(lie: Array, leaf: int) -> Array:
	return Board.search(lie, [1, 2, 3, 4, 5], func(s: Array, n: int) -> Variant:
		var to := s.duplicate()
		to[n - 1] = 1 - int(to[n - 1])
		return to, func(s: Array) -> bool: return flows(s)[-1] == leaf, 5)


## The words for where an arm of a fork leads.
func toward(n: int, arm: int) -> String:
	var to: int = (ARMS[n] as Array)[arm]
	if to >= 10:
		return word("at_" + what(to))
	match to:
		4: return word("middle")
		2: return word("outer", {"a": word("at_" + what(10))})
		3: return word("other_side")
		_: return word("between", {"a": word("at_" + what(13)), "b": word("at_" + what(14))})


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	var pts := {}
	for k: int in _lines:
		var l: Array[Vector3] = []
		for p: Vector3 in _lines[k]:
			l.append(Basis(Vector3.UP, -yaw) * (p - mid_))
		pts[k] = l
	carved("beds", mid_, yaw, Vector2(R + 0.6, R + 0.6), 1.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "beds", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "pts": pts, "draw": _draw_beds}))
	carved("crack", (_lines[1] as Array)[0], yaw, Vector2(1.2, 0.9), 1.4, func(c: PoiCanvas) -> void:
		lump(c, "ember", Vector3(0.0, 0.1, 0.12), Vector3(0.24, 0.2, 0.3), 0.1)
		PoiFine.put(c, "crack", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_crack}))
	lamp("glow", ((_lines[1] as Array)[0] as Vector3) + Vector3(0.0, 0.9, 0.0), "ember", 1.3, 3.5)
	for n in range(1, 6):
		carved("stone%d" % n, _lies_at(n, stone(n)), yaw + float(n) * 1.3, Vector2(0.45, 0.45), 0.8, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "boulder", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "n": n, "draw": _draw_boulder}), false, n)
	for leaf in range(10, 15):
		var w := what(leaf)
		var p := _end_at(leaf)
		carved("end%d" % leaf, p, yaw, Vector2(1.3, 1.1), 3.2, func(c: PoiCanvas) -> void:
			if w == "home" and tale != 1 and ended() != 0 and _how() == "home":
				lump(c, "ember", Vector3(0.0, 0.98, 0.0), Vector3(0.34, 0.16, 0.26), 0.2)
			if w == "pond" and tale == 2 and ended() != 0 and _how() == "pond":
				lump(c, "ember", Vector3(0.0, 0.12, 0.0), Vector3(0.26, 0.24, 0.26), 0.3)
			PoiFine.put(c, w, Vector3.ZERO, Basis.IDENTITY, {"solid": false, "what": w, "tale": tale, "over": ended() != 0, "how": _how(), "draw": _draw_end}), false, hash([w, tale, ended()]))
	var rest: Array[Transform3D] = []
	for i in BEADS:
		rest.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), mid_ - Vector3(0.0, 3.0, 0.0)))
	many("hot", rest, Vector2(0.45, 0.45), 0.6, func(c: PoiCanvas) -> void:
		lump(c, "ember", Vector3(0.0, 0.14, 0.0), Vector3(0.25, 0.15, 0.25), 0.15)
		PoiFine.put(c, "skin", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_skin}), 0, true)
	many("cold", rest, Vector2(0.45, 0.45), 0.6, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "lobe", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_lobe}), 1, true)
	gone("headlight")
	if ended() != 0:
		_cooled_for_good()
		return
	var who := pt(-3.4, -4.3)
	folk("who", tale_row().get("who", doc["who"]), who, StandIns.yaw_to(who, mid_), "idle_look")
	if tale == 2 and _rider.is_empty():
		_rider = beast("fire_salamander", (_lines[1] as Array)[0], yaw, "alert", 2.3)
	if not _rider.is_empty():
		_rider["shown"] = tale == 2
		_rider["pos"] = ((_lines[1] as Array)[1] as Vector3) + Vector3(0.0, 0.2, 0.0)


func _how() -> String:
	return String(end_row().get("id", "")) if ended() != 0 else ""


## Where the thing at an end stands: a step beyond the bed's last point.
func _end_at(leaf: int) -> Vector3:
	var from: Array = _lines[(1 if leaf < 10 else (2 if leaf == 10 else (4 if leaf < 13 else 5))) * 100 + leaf]
	var on: Vector3 = (from[-1] as Vector3) - (from[-3] as Vector3)
	on.y = 0.0
	return foot((from[-1] as Vector3) + on.normalized() * 0.85)


func _lies_at(n: int, arm: int) -> Vector3:
	return (_lines[n * 100 + int((ARMS[n] as Array)[arm])] as Array)[3]


## The black band it left, along the way it took (set down directly: along the way it would have had to take).
func _cooled_for_good() -> void:
	var nodes: Array[int] = [1]
	var goal := leaf_of(_how())
	for bits in 32:
		var lie := [bits & 1, (bits >> 1) & 1, (bits >> 2) & 1, (bits >> 3) & 1, (bits >> 4) & 1]
		if flows(lie)[-1] == goal and (num("way") == 0 or num("way") == bits + 1):
			nodes = flows(lie)
			break
	_run.assign(_lines[1])
	for i in nodes.size() - 1:
		_run.append_array((_lines[nodes[i] * 100 + nodes[i + 1]] as Array).slice(1))
	for i in mini(_run.size(), BEADS):
		put_one("cold", i, _bead(i))
	var at_ := _end_at(goal)
	if _how() == "pond" and tale != 2:
		lamp("warm", at_ + Vector3(0.0, 0.5, 0.0), "ember", 1.0, 3.0)
	elif tale != 1 or _how() == "pond":
		lamp("warm", at_ + Vector3(0.0, 1.5, 0.5), "ember", 1.7, 6.0)


func _bead(i: int) -> Transform3D:
	var on := (_run[mini(i + 1, _run.size() - 1)] - _run[maxi(i - 1, 0)])
	var turn := atan2(on.x, on.z) + 0.35 * sin(float(i) * 2.3)
	var k := 0.92 + 0.16 * sin(float(i) * 1.7)
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(k, 0.62 + 0.1 * sin(float(i) * 3.1), k)), _run[i] + Vector3(0.0, 0.01, 0.0))


func _clear_run() -> void:
	_run.assign(_lines[1])
	_taken = [1]
	_head = 0.0
	_shown = 0


## A bed: ash, run together in the middle, and a low lip of cinders on both sides.
static func _draw_beds(f: PoiFine, more: Dictionary) -> void:
	var uv := f._uv("ash")
	var pts: Dictionary = more["pts"]
	for k: int in pts:
		var l: Array[Vector3] = pts[k]
		var was: Array[Vector3] = []
		for i in l.size():
			var on := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
			var side := on.normalized().cross(Vector3.UP)
			var w := 0.32 + 0.04 * sin(float(i) * 1.9 + float(k))
			var now: Array[Vector3] = []
			for q: Vector2 in [Vector2(-1.45, 0.0), Vector2(-1.0, 0.1), Vector2(-0.6, 0.035), Vector2(0.6, 0.035), Vector2(1.0, 0.1), Vector2(1.45, 0.0)]:
				now.append(l[i] + side * q.x * w + Vector3(0.0, q.y, 0.0))
			if i > 0:
				for q in 5:
					var role := "ash" if q == 2 else "char"
					var core := (was[q] + now[q + 1]) * 0.5 - Vector3(0.0, 1.0, 0.0)
					var t0 := 0.75 if q == 2 else (1.5 if q == 0 or q == 4 else 1.1)
					f.tri(was[q], was[q + 1], now[q], core, f.shade(role, was[q], t0), f.shade(role, was[q + 1], t0), f.shade(role, now[q], t0), uv)
					f.tri(was[q + 1], now[q + 1], now[q], core, f.shade(role, was[q + 1], t0), f.shade(role, now[q + 1], t0), f.shade(role, now[q], t0), uv)
				if i % 2 == 0 and not f.coarse:
					for e: float in [-1.0, 1.0]:
						f.box(l[i] + side * e * w * (1.1 + 0.25 * f.r01()) + Vector3(0.0, 0.07, 0.0), Vector3(f.rr(0.07, 0.16), f.rr(0.06, 0.12), f.rr(0.07, 0.15)), "char", f.rr(1.0, 1.9), Basis(Vector3.UP, f.rr(0.0, 3.0)) * Basis(Vector3.RIGHT, 0.4), 0.7)
			was = now


## The crack: slabs the fire has pushed up, and it looks out between them.
static func _draw_crack(f: PoiFine, _more: Dictionary) -> void:
	for q in 9:
		var a := PI * (0.95 + 1.1 * float(q) / 8.0)
		var tall := 0.42 + 0.42 * sin(PI * float(q) / 8.0) + 0.1 * sin(float(q) * 2.4)
		f.box(Vector3(cos(a) * 0.62, tall * 0.42, sin(a) * 0.5), Vector3(0.34, tall, 0.2), "char", 1.25 + 0.3 * sin(float(q) * 1.9), Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, -0.35), 0.55)
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * 0.45, 0.1, 0.35), Vector3(0.32, 0.26, 0.4), "char", 1.4, Basis(Vector3.UP, e * 0.5), 0.7)


static func _draw_boulder(f: PoiFine, more: Dictionary) -> void:
	var n := float(more["n"])
	f.skin(7, 11, "stone", func(t: float, a: float) -> Vector3:
		var r := 0.33 * sin(PI * clampf(t, 0.02, 0.98)) * (1.0 + 0.16 * sin(a * 2.0 + n) + 0.1 * sin(a * 3.0 + t * 7.0 + n * 2.0))
		return Vector3(cos(a) * r, 0.02 + 0.52 * t, sin(a) * r * 0.86), func(t: float, a: float) -> float: return 0.85 + 0.4 * t + 0.08 * sin(a * 4.0 + n))


## What swims on it: thin plates of black crust, and the fire between them.
static func _draw_skin(f: PoiFine, _more: Dictionary) -> void:
	for q in 5:
		var a := float(q) * 2.4
		var r := 0.06 + 0.032 * float(q)
		f.box(Vector3(cos(a) * r, 0.285 - 0.012 * float(q), sin(a) * r), Vector3(0.11, 0.022, 0.085), "char", 0.9, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12 * sin(a * 3.0)), 0.8)


## ... and cold: a rope of black stone, fold over fold.
static func _draw_lobe(f: PoiFine, _more: Dictionary) -> void:
	for q in 4:
		var z := -0.17 + 0.115 * float(q)
		f.lathe(PackedVector2Array([Vector2(0.0, -0.26), Vector2(0.07, -0.25), Vector2(0.12, -0.12), Vector2(0.125, 0.1), Vector2(0.07, 0.25), Vector2(0.0, 0.26)]), 8, "char", 1.5 + 0.35 * float(q % 2), 1.0,
			Transform3D(Basis(Vector3.UP, 0.25 * sin(float(q) * 2.0)) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.07 + 0.02 * float(q % 2), z)))


## What is at the beds' ends.
static func _draw_end(f: PoiFine, more: Dictionary) -> void:
	var over := bool(more["over"])
	match String(more["what"]):
		"home":
			if int(more["tale"]) == 1:
				_draw_clutch(f, over, String(more["how"]))
			else:
				_draw_forge(f)
		"pond":
			if int(more["tale"]) == 2:
				for q in 9:                                  # a ring of stones, and a log that children sit on
					var a := TAU * float(q) / 9.0
					f.box(Vector3(cos(a) * 0.46, 0.09, sin(a) * 0.46), Vector3(0.24, 0.2, 0.19), "stone", 0.85 + 0.12 * float(q % 3), Basis(Vector3.UP, -a + 0.3), 0.75)
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.4, 0.03), Vector2(0.44, 0.0)]), 16, "ash", 0.9)
				for q in 5:
					var a := float(q) * 1.3
					f.pole(Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3), Vector3(cos(a + 2.7) * 0.2, 0.17, sin(a + 2.7) * 0.2), 0.03, 0.025, "char", 1.2, 6)
				f.pole(Vector3(-0.8, 0.14, 0.95), Vector3(0.75, 0.15, 0.85), 0.14, 0.13, "bark", 1.1, 9)
			else:
				f.lathe(PackedVector2Array([Vector2(0.98, 0.055), Vector2(0.55, 0.06), Vector2(0.0, 0.06)]), 28, "water", 1.3, 0.85)
				for q in 21:
					var a := TAU * float(q) / 21.0
					f.box(Vector3(cos(a) * 1.02, 0.06, sin(a) * 0.87), Vector3(0.27, 0.17 + 0.07 * sin(float(q) * 2.7), 0.21), "stone" if q % 4 != 0 else "moss", 0.9 + 0.12 * float(q % 3), Basis(Vector3.UP, -a + 0.4 * sin(float(q))), 0.78)
				for q in 7:                                  # rushes
					f.pole(Vector3(0.75 + 0.04 * float(q), 0.0, 0.62 - 0.07 * float(q)), Vector3(0.82 + 0.08 * float(q), 0.7 + 0.1 * sin(float(q) * 2.0), 0.7 - 0.06 * float(q)), 0.014, 0.006, "crop", 0.8, 4)
				if over and String(more["how"]) == "pond":    # what whoever bathes there has left on the stones
					f.cloth(8, 5, func(u: float, v: float) -> Vector3: return Vector3(-1.15 + 0.36 * u, 0.19 + 0.03 * sin(u * 9.0) - 0.13 * v * v, 0.1 + 0.42 * v), func(_u: float, _v: float) -> String: return "canvas")
		"cabbage":
			for x in 4:
				f.box(Vector3(-0.66 + 0.44 * float(x), 0.06, 0.15), Vector3(0.3, 0.14, 1.5), "soil", 0.95, Basis.IDENTITY, 0.7)
				for z in 3:
					var at := Vector3(-0.66 + 0.44 * float(x), 0.13, -0.35 + 0.5 * float(z))
					f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.02), Vector2(0.13, 0.1), Vector2(0.09, 0.18), Vector2(0.0, 0.21)]), 10, "crop", 1.2, 1.0, Transform3D(Basis.IDENTITY, at))
					for q in 6:                              # its outer leaves
						var a := TAU * float(q) / 6.0 + float(x + z)
						f.cloth(3, 3, func(u: float, v: float) -> Vector3: return at + Basis(Vector3.UP, a) * Vector3((u - 0.5) * 0.19 * sin(PI * clampf(v + 0.2, 0.0, 1.0)), 0.02 + 0.14 * v * v, 0.07 + 0.15 * v), func(_u: float, _v: float) -> String: return "leaf")
		"fence":
			for q in 3:
				var was := f.t
				f.t = f.t * Transform3D(Basis(Vector3.UP, 0.12 * float(q - 1)), Vector3(-0.9 + 0.9 * float(q), 0.0, 0.1 * absf(float(q - 1))))
				f._hurdle({"w": 0.95, "h": 0.95})
				f.t = was
		"nest":                                              # a broody hen's, in an old hat
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.42, 0.02), Vector2(0.45, 0.07), Vector2(0.27, 0.1), Vector2(0.25, 0.24), Vector2(0.2, 0.24), Vector2(0.18, 0.1), Vector2(0.0, 0.08)]), 18, "straw", 0.8)
			for q in 26:
				var a := float(q) * 2.4
				f.pole(Vector3(cos(a) * 0.18, 0.2, sin(a) * 0.18), Vector3(cos(a + 0.9) * 0.3, 0.27 + 0.05 * sin(float(q)), sin(a + 0.9) * 0.3), 0.008, 0.004, "straw", 1.15, 3)
			for q in 4:
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.03), Vector2(0.035, 0.07), Vector2(0.0, 0.1)]), 9, "egg", 1.1, 1.0, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-0.07 + 0.07 * float(q % 3), 0.2, -0.05 + 0.08 * float(q / 2))))
		"near":                                              # one of them lies too far out
			if not over:
				_draw_egg(f, Vector3(0.0, 0.0, 0.1), 0.28, 0.95)
			f.lathe(PackedVector2Array([Vector2(0.55, 0.0), Vector2(0.47, 0.08), Vector2(0.3, 0.03), Vector2(0.0, 0.03)]), 18, "ash", 0.9)
		_:                                                   # mud
			f.lathe(PackedVector2Array([Vector2(0.78, 0.0), Vector2(0.72, 0.035), Vector2(0.4, 0.03), Vector2(0.0, 0.035)]), 22, "soil", 0.3, 0.8)
			for q in 5:
				var a := float(q) * 2.2
				f.lathe(PackedVector2Array([Vector2(0.09, 0.05), Vector2(0.05, 0.09), Vector2(0.0, 0.1)]), 9, "soil", 0.38, 1.0, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.5, 0.0, sin(a) * 0.4)))


static func _draw_egg(f: PoiFine, at: Vector3, r: float, tone: float) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.7, r * 0.18), Vector2(r, r * 0.9), Vector2(r * 0.82, r * 1.7), Vector2(r * 0.42, r * 2.3), Vector2(0.0, r * 2.5)]), 18, "egg", tone, 1.0, Transform3D(Basis(Vector3.BACK, 0.14 * sin(at.x * 9.0)), at),
		func(u: float, v: float) -> float: return 0.72 if sin(u * 40.0 + v * 9.0) * sin(u * 23.0 - v * 17.0) > 0.45 else 1.0)


## Two of the three, as large as buckets (the third has rolled out to the next bed); afterwards both, and the shell of the third.
static func _draw_clutch(f: PoiFine, over: bool, how: String) -> void:
	f.lathe(PackedVector2Array([Vector2(0.95, 0.0), Vector2(0.85, 0.14), Vector2(0.62, 0.05), Vector2(0.0, 0.04)]), 22, "ash", 1.0)
	if over and how == "home":
		_draw_egg(f, Vector3(-0.34, 0.03, 0.1), 0.27, 1.0)
		_draw_egg(f, Vector3(0.3, 0.03, 0.26), 0.25, 1.05)
		for e: float in [-1.0, 1.0]:                         # two halves, and nobody in them
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.18, 0.05), Vector2(0.27, 0.22), Vector2(0.25, 0.3), Vector2(0.235, 0.22), Vector2(0.15, 0.08), Vector2(0.0, 0.04)]), 14, "egg", 1.1, 1.0, Transform3D(Basis(Vector3.BACK, e * 0.8), Vector3(0.08 + e * 0.24, 0.06, -0.38)))
		return
	if over:
		return
	_draw_egg(f, Vector3(-0.34, 0.03, 0.1), 0.27, 1.0)
	_draw_egg(f, Vector3(0.3, 0.03, 0.26), 0.25, 1.05)


## A hearth in the open: a block of brick, a hood over it on two posts, bellows, and the anvil on its stump.
static func _draw_forge(f: PoiFine) -> void:
	for y in 5:
		for x in 4:
			for z: float in [-1.0, 1.0]:
				f.box(Vector3(-0.465 + 0.31 * float(x) - 0.06 * float(y % 2), 0.09 + 0.175 * float(y), z * 0.36), Vector3(0.295, 0.16, 0.2), "stone", 0.8 + 0.11 * float((x * 3 + y) % 3))
		for z in 2:
			for e: float in [-1.0, 1.0]:
				f.box(Vector3(e * 0.55, 0.09 + 0.175 * float(y), -0.13 + 0.27 * float(z)), Vector3(0.2, 0.16, 0.255), "stone", 0.85 + 0.1 * float((z + y) % 3))
	f.box(Vector3(0.0, 0.84, 0.0), Vector3(0.95, 0.06, 0.6), "char", 0.8)
	for q in 10:
		f.box(Vector3(-0.35 + 0.08 * float(q), 0.9, 0.12 * sin(float(q) * 2.1)), Vector3(0.1, 0.07, 0.09), "char", 1.0 + 0.25 * float(q % 2), Basis(Vector3.UP, float(q)))
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * 0.6, 1.3, -0.3), Vector3(0.1, 1.05, 0.1), "timber", 1.0)
	f.box(Vector3(0.0, 2.05, -0.1), Vector3(1.4, 0.75, 0.95), "stone", 0.75, Basis.IDENTITY, 0.35)
	f.box(Vector3(0.0, 2.75, -0.1), Vector3(0.42, 0.75, 0.34), "stone", 0.85, Basis.IDENTITY, 0.9)
	f.box(Vector3(0.0, 1.68, -0.1), Vector3(1.48, 0.09, 1.03), "timber", 0.9)
	f.pole(Vector3(1.0, 0.0, 0.75), Vector3(1.0, 0.46, 0.75), 0.2, 0.19, "timber", 0.9, 10)
	f.box(Vector3(1.0, 0.53, 0.75), Vector3(0.24, 0.13, 0.2), "iron", 0.9, Basis.IDENTITY, 0.6)      # theme-lint: ok (a palette role of PoiStyle)
	f.box(Vector3(1.0, 0.66, 0.75), Vector3(0.42, 0.12, 0.17), "iron", 1.15)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.06, 0.12), Vector2(0.0, 0.27)]), 9, "iron", 1.15, 0.8, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.8, 0.67, 0.75)))      # theme-lint: ok (a palette role of PoiStyle)
	for q in 3:                                              # the bellows
		f.box(Vector3(-1.0, 0.62 + 0.1 * float(q), 0.1), Vector3(0.46, 0.07, 0.7), "hide" if q == 1 else "timber", 1.0, Basis(Vector3.RIGHT, 0.14 * float(q - 1)), 0.9)
	f.pole(Vector3(-0.98, 0.0, 0.1), Vector3(-0.98, 0.6, 0.1), 0.05, 0.05, "timber", 0.9)


# ------------------------------------------------------------------ he rolls them

func spots() -> Array:
	if ended() != 0 or mode == DONE:
		return []
	if num("met") == 0:
		return [{"key": "talk", "at": _talk_at, "text": word("talk"), "reach": 1.3}]
	var l: Array = []
	for n in range(1, 6):
		if not _rolls.has(n):
			l.append({"key": "roll%d" % n, "at": _spot[n], "text": word("roll", {"to": toward(n, stone(n))}), "reach": 1.0})
	return l


func use(key: String) -> void:
	if key == "talk":
		put("met", 1)
		mode = COMES
		began = time
		show(word("met_title"), word("met_text"))
		return
	var n := int(key.trim_prefix("roll"))
	if _taken.has(n) and mode == RUNS and _at_fork(n) <= _head:
		say("too_late")
		return
	gone("shows")
	var to := 1 - stone(n)
	put("s%d" % n, to + 1)
	_rolls[n] = true
	sound("pl_stone_settle_%d" % (1 + n % 3), _spot[n], 2.0)
	say("rolled", {"to": toward(n, 1 - to)})


## How far along its way the fire stands at a fork it has been led to (INF: not yet).
func _at_fork(n: int) -> float:
	var far_ := 0.0
	for i in _taken.size():
		if i == 0:
			far_ = float((_lines[1] as Array).size() - 1)
		else:
			far_ += float((_lines[_taken[i - 1] * 100 + _taken[i]] as Array).size() - 1)
		if _taken[i] == n:
			return far_ * STEP_M
	return INF


func near(dt: float, p: Vector3) -> void:
	for n: int in _rolls.keys():
		var node_ := get_thing("stone%d" % n)
		var goal := _lies_at(n, stone(n))
		if node_ == null or flat(node_.global_position, goal) < 0.03:
			_rolls.erase(n)
			continue
		node_.global_position = node_.global_position.move_toward(goal, dt * 1.6)
		node_.rotate_object_local(Vector3.RIGHT, dt * 4.5)
	if ended() != 0 or num("met") == 0 or flat(p, mid_) > rule("lost_m"):
		return
	match mode:
		COMES:
			if time - began > rule("comes_s"):
				mode = RUNS
				_clear_run()
				_wipe("cold")
				sound("pl_lava_glop_1", _run[0], 4.0)
				say("comes" if num("fails") == 0 else "comes_again")
				_tail(1)
		RUNS:
			_creep(dt)
		COLD:
			if time - began > 5.0:
				mode = COMES
				began = time - rule("comes_s") + rule("again_s")


func _wipe(name: String) -> void:
	for i in BEADS:
		put_one(name, i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), mid_ - Vector3(0.0, 3.0, 0.0)))


func _creep(dt: float) -> void:
	_head += rule("mps") * dt
	var last := _taken[-1]
	if last < 10 and _head >= _at_fork(last):                # the fork: it takes the side that is open now
		var to: int = (ARMS[last] as Array)[1 - stone(last)]
		_taken.append(to)
		_run.append_array((_lines[last * 100 + to] as Array).slice(1))
		sound("pl_lava_glop_2", _spot[last], 3.0)
		_tail(to)
	while _shown < mini(_run.size(), BEADS) and float(_shown) * STEP_M <= _head:
		put_one("hot", _shown, _bead(_shown))
		_shown += 1
		if _shown % 3 == 0:
			var at_ := _run[_shown - 1]
			lamp("headlight", at_ + Vector3(0.0, 0.45, 0.0), "ember", 1.8, 2.6)
	if not _rider.is_empty():
		var i := clampi(int(_head / STEP_M), 0, _run.size() - 1)
		var on := _run[mini(i + 1, _run.size() - 1)]
		_rider["pos"] = _run[i].lerp(on, clampf(_head / STEP_M - float(i), 0.0, 1.0)) + Vector3(0.0, 0.2, 0.0)
	if _taken[-1] >= 10 and _head >= float(_run.size() - 1) * STEP_M:
		_arrives(_taken[-1])


## In the third tale somebody sits on it, and says with the tail where it would like to go.
func _tail(n: int) -> void:
	if tale != 2 or n >= 10:
		return
	for arm in 2:
		var lie := [0, 0, 0, 0, 0]
		for bits in 32:
			for k in 5:
				lie[k] = (bits >> k) & 1
			if int(lie[n - 1]) == 1 - arm and _from(lie, n) == leaf_of("pond"):
				say("tail", {"to": toward(n, arm)})
				return
	say("tail_none")


static func _from(lie: Array, n: int) -> int:
	while n < 10:
		n = int((ARMS[n] as Array)[1 - int(lie[n - 1])])
	return n


func _arrives(leaf: int) -> void:
	var w := what(leaf)
	var at_ := _end_at(leaf)
	if w == "home" or w == "pond":
		mode = DONE
		var lie := stones()
		for i in _taken.size() - 1:                         # as it went, not as a stone may lie by now
			lie[_taken[i] - 1] = 1 - (ARMS[_taken[i]] as Array).find(_taken[i + 1])
		put("way", 1 + int(lie[0]) + 2 * int(lie[1]) + 4 * int(lie[2]) + 8 * int(lie[3]) + 16 * int(lie[4]))
		sound("pe_tool_stoke_1" if w == "home" else ("pe_tool_quench_1" if tale != 2 else "pl_hearth"), at_, 4.0)
		end(w)
		return
	mode = COLD
	began = time
	put("fails", num("fails") + 1)
	for i in mini(_run.size(), BEADS):
		put_one("cold", i, _bead(i))
	_wipe("hot")
	gone("headlight")
	sound("pe_tool_quench_2", at_, 2.0)
	if not _rider.is_empty():
		_rider["pos"] = ((_lines[1] as Array)[1] as Vector3) + Vector3(0.0, 0.2, 0.0)
	tell(word("fail_" + w))
	if w == "cabbage" and num("paid") == 0 and can_pay(2):
		put("paid", 1)
		give({"cost_cp": 2})
	if num("fails") >= 2:
		var todo := plan(stones(), leaf_of("home"))
		if not todo.is_empty():
			say("hint", {"to": toward(int(todo[0]), 1 - stone(int(todo[0]))), "n": str(todo.size())})
			lamp("shows", (_spot[int(todo[0])] as Vector3) + Vector3(0.0, 0.5, 0.0), "lamp", 1.8, 1.8)
