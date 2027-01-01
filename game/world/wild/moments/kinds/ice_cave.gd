extends PlaceMoment
## The ice cave: she has not stopped. Beside the cave lies a round of ice, seven by seven fields, boulders in it and a rim of snow. Whoever pushes
## off goes that way until a boulder or the rim stops him, and may not steer. Somebody goes to and fro there along one line, for ever: whoever
## comes to a stand on a field of that line stops it. Over the rim one walks off at any time.
## Kept: `met`, `lost` (how often he has gone off again with nothing done), `won` (it is stopped, and he has still to say how it goes on), `at` (on which field).

const Room := preload("res://world/wild/moments/moment_room.gd")
const Board := preload("res://world/wild/moments/moment_board.gd")
const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const SIZE := 1.2
const HALF := 3
const GATE := Vector2i(0, 3)               # by that field the snow is trodden down
const PUSH_M := 0.3                        # so far from the middle of a field he has pushed off
const LIFT := 0.05                         # the ice over the ground

enum {OFF, SLIDES, RESTS, STANDS, CAUGHT, WON}

var mode := OFF
var board: Board = null
var rocks: Array[Vector2i] = []
var line: Array[Vector2i] = []             # the fields of its way, from end to end
var line_2: Array[Vector2i] = []           # the one that runs beside it and is not meant (the dog)
var on := Vector2i.ZERO                    # the field he stands on, or is going to
var pushes := 0
var _floor := INF
var _from := Vector3.ZERO
var _gone := 0.0
var _rest := 0.0
var _still := 0.0
var _out := false                          # he has been seen off the ice
var _told := {}                            # what has been said since he came on
var _runs := 0.0                           # metres it has gone along its line
var _dog: Dictionary = {}
var _high: PackedFloat32Array = []         # the ice at its 8 x 8 corners, over the board's middle
var _who := Vector3.ZERO
var _ask := Vector3.ZERO


func ready() -> void:
	if board == null or _floor != floor_y:                 # (its ground has come)
		_floor = floor_y
		board = Board.new(self, Room.beside(self, SIZE * (float(HALF) + 0.9)), SIZE, HALF)
		_measure()
	rocks = _fields("rocks")
	line = _between(_fields("line"))
	line_2 = _between(_fields("line_2"))
	mode = WON if num("won") != 0 and ended() == 0 else OFF
	pushes = 0
	_out = false
	_told = {}
	_dog = {}
	_lay()


func _fields(key: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Array in tale_row().get(key, doc.get(key, [])):
		out.append(Vector2i(int(r[0]), int(r[1])))
	return out


## All the fields from the first of two to the second.
static func _between(two: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if two.size() < 2:
		return out
	var d: Vector2i = two[1] - two[0]
	for i in maxi(absi(d.x), absi(d.y)) + 1:
		out.append(two[0] + Vector2i(signi(d.x), signi(d.y)) * i)
	return out


func _measure() -> void:
	var mids := {}
	for x in range(-HALF, HALF + 1):
		for y in range(-HALF, HALF + 1):
			mids[Vector2i(x, y)] = board.at(Vector2i(x, y)).y
	_high.clear()
	for j in 8:                                            # no hump of the ground comes through it
		for i in 8:
			var q := PoiBody.turn(Vector2(float(i) - 3.5, float(j) - 3.5) * SIZE, board.yaw)
			var up := foot(board.mid + Vector3(q.x, 0.0, q.y)).y
			for e in 4:
				up = maxf(up, float(mids.get(Vector2i(i - 4 + (e & 1), j - 4 + (e >> 1)), up)))
			_high.append(up - board.mid.y)
	var q2 := PoiBody.turn(Vector2(1.5, 4.55) * SIZE, board.yaw)
	_who = foot(board.mid + Vector3(q2.x, 0.0, q2.y))
	var q3 := PoiBody.turn(Vector2(0.75, 5.2) * SIZE, board.yaw)
	_ask = foot(board.mid + Vector3(q3.x, 0.0, q3.y))


## How high the ice lies over the board's middle, at a point in fields from it.
static func ice_at(high: PackedFloat32Array, x: float, y: float) -> float:
	var u := clampf(x + 3.5, 0.0, 6.999)
	var v := clampf(y + 3.5, 0.0, 6.999)
	var i := int(u)
	var j := int(v)
	return LIFT + lerpf(lerpf(high[j * 8 + i], high[j * 8 + i + 1], u - float(i)), lerpf(high[j * 8 + i + 8], high[j * 8 + i + 9], u - float(i)), v - float(j))


## A point of the ice, in fields from its middle.
func on_ice(f: Vector2) -> Vector3:
	var q := PoiBody.turn(f * SIZE, board.yaw)
	return board.mid + Vector3(q.x, ice_at(_high, f.x, f.y), q.y)


# ------------------------------------------------------------------ the rule

## Where he comes to a stand who pushes off from `f` that way.
static func slide(f: Vector2i, way: Vector2i, stones: Array[Vector2i]) -> Vector2i:
	var to := f
	while maxi(absi(to.x + way.x), absi(to.y + way.y)) <= HALF and not stones.has(to + way):
		to += way
	return to


## The fewest pushes from a field on to one of those, as the ways he goes.
static func way_to(from: Vector2i, stones: Array[Vector2i], to: Array[Vector2i]) -> Array:
	return Board.search(from, Board.WAYS, func(f: Vector2i, w: Vector2i) -> Variant:
		var g := slide(f, w, stones)
		return g if g != f else null, func(f: Vector2i) -> bool: return to.has(f), 9)


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	var high := _high
	var stones := rocks
	var worn := line
	var how := String(end_row().get("stays", "")) if ended() != 0 else ""
	var sig := hash([_high, rocks, line])
	carved("ice", board.mid, board.yaw, Vector2(4.9, 4.9), 1.2, func(c: PoiCanvas) -> void:
		_icy(c)
		PoiFine.put(c, "ice", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "high": high, "line": worn, "draw": _draw_ice})
		PoiFine.put(c, "rim", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "high": high, "draw": _draw_rim}), false, sig)
	var stops: Array = []
	for f in rocks:
		stops.append([Vector3(float(f.x) * SIZE, ice_at(_high, float(f.x), float(f.y)) + 0.35, float(f.y) * SIZE), Vector3(0.62, 0.8, 0.62), Basis.IDENTITY])
	carved("rocks", board.mid, board.yaw, Vector2(4.9, 4.9), 2.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "rocks", Vector3.ZERO, Basis.IDENTITY, {"high": high, "rocks": stones, "stops": stops, "draw": _draw_rocks}), true, sig)
	var hangs := how if how != "" else rule_word("hangs")
	var post := foot(_who + (_who - _ask).normalized() * 0.75)
	carved("post", post, StandIns.yaw_to(post, _ask), Vector2(0.7, 0.7), 2.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "post", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "holds": hangs, "draw": _draw_post}), false, hash(hangs))
	lamp("light", post + Vector3(0.0, 1.9, 0.0) + (_ask - post).normalized() * 0.35, "lamp", 0.8, 7.0)
	if tale_row().has("bank"):                              # the high drift he could go through
		var b: Array = tale_row()["bank"]
		var at_b := on_ice(Vector2(float(b[0]), float(b[1])))
		carved("bank", at_b, StandIns.yaw_to(at_b, board.mid), Vector2(1.9, 1.1), 3.0, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "bank", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "hole": how == "hole", "draw": _draw_bank}), false, hash(how))
	if int(rule("ball")) == 1 and how != "ball":
		carved("ball", on_ice(Vector2(line[0])), 0.0, Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "ball", Vector3(0.0, 0.17, 0.0), Basis.IDENTITY, {"solid": false, "draw": _draw_ball}))
	if how == "" or how == "pair":
		folk("waits", tale_row().get("waits", doc["waits"]), _who, StandIns.yaw_to(_who, _ask), rule_word("waits_does"))
	_runner(how)


func rule_word(key: String) -> String:
	return String(tale_row().get(key, doc.get(key, "")))


## Whoever goes to and fro: a person, or the dog beside its ball.
func _runner(how: String) -> void:
	if how not in ["", "pair", "runs"]:
		return
	var w := it_at()
	if int(rule("ball")) == 1:
		_dog = beast("dog", on_ice(Vector2(line_2[0])), 0.0, "stand", 1.0)
	elif bool(rule("pale")):
		ghost("runs", tale_row().get("runs", doc["runs"]), w, 0.0, "hawk", "", 0.3)
	else:
		folk("runs", tale_row().get("runs", doc["runs"]), w, 0.0, "hawk")
	if mode == WON:
		_stand_by(on_ice(Vector2(_kept())))


func _kept() -> Vector2i:
	return line[clampi(num("at"), 0, line.size() - 1)]


## Where it is on its line just now.
func it_at() -> Vector3:
	return on_ice(_along(line, _runs))


func _along(l: Array[Vector2i], metres: float) -> Vector2:
	var long := float(l.size() - 1)
	var k := pingpong(metres / SIZE, long)
	return Vector2(l[0]).lerp(Vector2(l[-1]), k / long)


static func _icy(c: PoiCanvas) -> void:
	Kit.role(c, "ice", "glacierice", "glacier", false, VoxelPalette.Surface.GLASS)


## A sheet that lies as the ground does, blown clear, cracked here and there, and one line in it worn white.
static func _draw_ice(f: PoiFine, more: Dictionary) -> void:
	var high: PackedFloat32Array = more["high"]
	var at_ := func(u: float, v: float) -> Vector3:
		var q := Vector2(u - 0.5, v - 0.5) * 7.5
		q *= minf(1.0, 3.78 / maxf(pow(pow(absf(q.x), 7.0) + pow(absf(q.y), 7.0), 1.0 / 7.0), 0.01))      # as far as under the snow
		return Vector3(q.x * SIZE, ice_at(high, q.x, q.y), q.y * SIZE)
	f.cloth(21, 21, at_, func(_u: float, _v: float) -> String: return "ice")
	for q in 15:                                           # cracks, each a few crooked strokes
		var p := Vector2(f.rr(-3.2, 3.2), f.rr(-3.2, 3.2))
		var a := f.rr(0.0, TAU)
		for k in 4:
			a += f.rr(-0.7, 0.7)
			var to := (p + Vector2(cos(a), sin(a)) * f.rr(0.2, 0.55)).clampf(-3.4, 3.4)
			_scratch(f, high, p, to, 0.02, "ice", 1.5)
			p = to
	var l: Array = more["line"]
	var d := Vector2((l[-1] as Vector2i) - (l[0] as Vector2i)).normalized()
	var side := Vector2(-d.y, d.x)
	for q in 9:                                            # so many years of skates
		var off := side * (float(q) - 4.0) * 0.045
		var n := (l.size() - 1) * 2
		for k in n:
			var a := Vector2(l[0]).lerp(Vector2(l[-1]), float(k) / float(n)) + off
			var b := Vector2(l[0]).lerp(Vector2(l[-1]), float(k + 1) / float(n)) + off
			_scratch(f, high, a, b, 0.03, "snow", 1.1)


## A stroke on the ice from a to b (in fields), so many metres wide.
static func _scratch(f: PoiFine, high: PackedFloat32Array, a: Vector2, b: Vector2, wide: float, role: String, tone: float) -> void:
	var p := Vector3(a.x * SIZE, ice_at(high, a.x, a.y) + 0.008, a.y * SIZE)
	var q := Vector3(b.x * SIZE, ice_at(high, b.x, b.y) + 0.008, b.y * SIZE)
	var s := Vector3(-(q - p).z, 0.0, (q - p).x).normalized() * wide * 0.5
	var col := f.shade(role, p, tone)
	f.tri(p - s, p + s, q - s, p + Vector3.DOWN, col, col, col, f._uv(role))
	f.tri(p + s, q + s, q - s, p + Vector3.DOWN, col, col, col, f._uv(role))


## Snow shovelled and blown up round it; at the gate it is trodden flat.
static func _draw_rim(f: PoiFine, more: Dictionary) -> void:
	var high: PackedFloat32Array = more["high"]
	var gate := Vector2(GATE)
	f.skin(72, 9, "snow", func(t: float, a: float) -> Vector3:
		var p := Vector2.from_angle(TAU * t)
		var r := 3.78 / pow(pow(absf(p.x), 7.0) + pow(absf(p.y), 7.0), 1.0 / 7.0)
		var c := p * r
		var low := smoothstep(0.55, 1.15, c.distance_to(gate + Vector2(0.0, 0.78)))
		var wide := (0.26 + 0.2 * VoxelVolume.value_noise(cos(TAU * t) * 5.0 + 9.0, sin(TAU * t) * 5.0 + 9.0, 5)) * (0.4 + 0.6 * low)
		var up := 0.3 + 0.28 * VoxelVolume.value_noise(cos(TAU * t) * 4.0 + 31.0, sin(TAU * t) * 4.0 + 7.0, 6)
		var o := p * cos(a) * wide
		return Vector3((c.x + o.x) * SIZE, ice_at(high, c.x, c.y) - 0.1 + maxf(sin(a), -0.3) * (up * low + 0.11), (c.y + o.y) * SIZE),
		func(_t: float, a: float) -> float: return 0.9 + 0.16 * sin(a))


static func _draw_rocks(f: PoiFine, more: Dictionary) -> void:
	var high: PackedFloat32Array = more["high"]
	for r: Vector2i in more["rocks"]:
		var foot_ := Vector3(float(r.x) * SIZE, ice_at(high, float(r.x), float(r.y)) - 0.05, float(r.y) * SIZE)
		var tall := f.rr(0.62, 0.92)
		var own := f.rr(0.0, 50.0)
		var shape_ := func(t: float, a: float) -> Vector3:
			var w := 0.47 * sqrt(maxf(1.0 - pow(t, 3.2), 0.0)) * (0.86 + 0.3 * VoxelVolume.value_noise(cos(a) * 1.6 + own, sin(a) * 1.6 + t * 2.0 + own, 9))
			return foot_ + Vector3(cos(a) * w, t * tall, sin(a) * w)
		f.skin(8, 11, "stone", shape_, func(t: float, a: float) -> float: return 0.55 + 0.4 * t + 0.12 * sin(a * 3.0 + own))
		f.skin(4, 11, "snow", func(t: float, a: float) -> Vector3:                # what has stayed on top of it
			var p: Vector3 = shape_.call(0.72 + 0.28 * t + 0.05 * sin(a * 2.0 + own) * (1.0 - t), a)
			return p + Vector3(cos(a) * 0.02 * (1.0 - t), 0.05 * sqrt(t) + 0.015, sin(a) * 0.02 * (1.0 - t)), func(_t: float, _a: float) -> float: return 1.05)


## A post by the gate with a lantern on its arm, and on its nail what has been left there.
static func _draw_post(f: PoiFine, more: Dictionary) -> void:
	f.pole(Vector3(0.0, -0.3, 0.0), Vector3(0.03, 2.05, 0.0), 0.06, 0.05, "timber", 0.9, 8)
	f.pole(Vector3(0.02, 1.85, 0.0), Vector3(0.02, 2.0, 0.42), 0.026, 0.02, "timber", 0.85)
	f.pole(Vector3(0.02, 1.98, 0.36), Vector3(0.02, 1.86, 0.36), 0.006, 0.006, "iron", 0.9, 4)      # theme-lint: ok (a palette role)
	f.lathe(PackedVector2Array([Vector2(0.0, 1.62), Vector2(0.075, 1.62), Vector2(0.08, 1.65), Vector2(0.055, 1.66)]), 8, "iron", 0.9, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.02, 0.0, 0.36)))      # theme-lint: ok (a palette role)
	f.lathe(PackedVector2Array([Vector2(0.052, 1.66), Vector2(0.056, 1.72), Vector2(0.05, 1.79)]), 8, "lamp", 1.2, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.02, 0.0, 0.36)))
	f.lathe(PackedVector2Array([Vector2(0.082, 1.79), Vector2(0.02, 1.86), Vector2(0.0, 1.87)]), 8, "iron", 0.9, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.02, 0.0, 0.36)))      # theme-lint: ok (a palette role)
	f.pole(Vector3(0.0, 1.45, 0.03), Vector3(0.0, 1.48, 0.15), 0.011, 0.009, "iron", 1.2, 5)      # theme-lint: ok (a palette role)
	match String(more["holds"]):
		"skates":
			for s: float in [-1.0, 1.0]:
				_draw_skate(f, Transform3D((Basis(Vector3.BACK, 1.57 + 0.2 * s) * Basis(Vector3.RIGHT, 0.9)).scaled_local(Vector3.ONE * 1.25), Vector3(0.1 * s, 1.1 - 0.05 * s, 0.14)))
				f.pole(Vector3(0.0, 1.46, 0.13), Vector3(0.085 * s, 1.17 - 0.05 * s, 0.13), 0.007, 0.007, "hide", 0.8, 4)
		"ball":
			for q in 9:                                  # in a net
				var a := TAU * float(q) / 9.0
				f.pole(Vector3(0.0, 1.47, 0.14), Vector3(cos(a) * 0.15, 1.2, 0.17 + sin(a) * 0.15), 0.006, 0.006, "rope", 1.0, 4)
				f.pole(Vector3(cos(a) * 0.15, 1.2, 0.17 + sin(a) * 0.15), Vector3(cos(a + 0.7) * 0.1, 1.02, 0.17 + sin(a + 0.7) * 0.1), 0.006, 0.006, "rope", 1.0, 4)
			_ball_at(f, Vector3(0.0, 1.14, 0.17))
		"coat":
			_draw_coat(f)
		"bowl":                                          # at its foot, with what was for the dog
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.19, 0.1), Vector2(0.17, 0.1), Vector2(0.1, 0.03), Vector2(0.0, 0.03)]), 16, "plank", 1.1, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.02, 0.34)))
			for q in 6:
				var a := TAU * float(q) / 6.0
				f.box(Vector3(-0.1 + cos(a) * 0.06, 0.09, 0.34 + sin(a) * 0.06), Vector3(0.06, 0.05, 0.05), "flesh" if q % 2 == 0 else "snow", 1.0, Basis(Vector3.UP, a), 0.7)
		"wreath":
			for q in 26:
				var a := TAU * float(q) / 26.0
				var on_ := Vector3(sin(a) * 0.13, 1.34 + cos(a) * 0.13, 0.11)
				f.box(on_, Vector3(0.03, 0.075, 0.03), "leaf", f.rr(0.8, 1.3), Basis(Vector3.BACK, -a + f.rr(0.2, 1.1)), 0.3)
				if q % 4 == 0:
					f.box(on_ + Vector3(0.0, 0.0, 0.025), Vector3.ONE * 0.032, "bone", 1.3, Basis(Vector3.ONE.normalized(), a))
		"hat":
			_draw_hat(f, Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.0, 1.43, 0.1)))


## A child's coat of sheepskin, the wool inward, hung up by its collar.
static func _draw_coat(f: PoiFine) -> void:
	var at_ := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var wide := lerpf(0.1, 0.235, pow(v, 0.6)) * (1.0 + 0.05 * sin(a * 6.0) * v)
		return Vector3(sin(a) * wide, 1.47 - v * 0.62, 0.15 + cos(a) * wide * 0.42)
	f.cloth(20, 8, at_, func(u: float, v: float) -> String: return "canvas" if v > 0.9 or v < 0.1 or absf(fposmod(u + 0.5, 1.0) - 0.5) < 0.05 else "hide")
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(0.13 * s, 1.38, 0.15), Vector3(0.25 * s, 1.03, 0.17), 0.06, 0.055, "hide", 1.15, 8)
		f.pole(Vector3(0.25 * s, 1.04, 0.17), Vector3(0.258 * s, 0.99, 0.171), 0.066, 0.066, "canvas", 1.1, 8)


## A runner of bone under a block of wood, and its straps.
static func _draw_skate(f: PoiFine, t: Transform3D) -> void:
	f.box(t * Vector3(0.0, 0.05, 0.0), Vector3(0.24, 0.035, 0.07), "plank", 0.9, t.basis, 0.9)
	f.box(t * Vector3(0.0, 0.015, 0.0), Vector3(0.28, 0.035, 0.014), "iron", 1.3, t.basis)      # theme-lint: ok (a palette role)
	f.box(t * Vector3(0.145, 0.04, 0.0), Vector3(0.02, 0.07, 0.014), "iron", 1.3, t.basis)      # theme-lint: ok (a palette role)
	for x: float in [-0.07, 0.06]:
		f.box(t * Vector3(x, 0.075, 0.0), Vector3(0.022, 0.02, 0.085), "hide", 0.8, t.basis)


## A tall hat, brushed for the day.
static func _draw_hat(f: PoiFine, t: Transform3D) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.175, 0.012), Vector2(0.1, 0.02), Vector2(0.095, 0.14), Vector2(0.11, 0.27), Vector2(0.0, 0.275)]), 18, "dark", 1.5, 1.0, t)
	f.lathe(PackedVector2Array([Vector2(0.101, 0.02), Vector2(0.103, 0.03), Vector2(0.101, 0.06)]), 18, "cloth", 1.0, 1.0, t)


static func _draw_ball(f: PoiFine, _more: Dictionary) -> void:
	_ball_at(f, Vector3.ZERO)


## Of leather, in eight pieces, sewn.
static func _ball_at(f: PoiFine, at_b: Vector3) -> void:
	var prof := PackedVector2Array()
	for q in 9:
		var a := -PI * 0.5 + PI * float(q) / 8.0
		prof.append(Vector2(cos(a) * 0.15, sin(a) * 0.15))
	f.lathe(prof, 16, "hide", 1.3, 1.0, Transform3D(Basis.IDENTITY, at_b), func(u: float, _v: float) -> float: return 1.25 if int(u * 8.0) % 2 == 0 else 0.75)


## A drift higher than a man; he who went through it had a tall hat on and his arms out.
static func _draw_bank(f: PoiFine, more: Dictionary) -> void:
	var hole := bool(more["hole"])
	var top := func(u: float) -> float: return 2.6 * pow(sin(PI * clampf(u * 0.96 + 0.02, 0.0, 1.0)), 0.55) * (0.97 + 0.05 * sin(u * 9.0))
	for side in 2:
		f.cloth(68, 60, func(u: float, v: float) -> Vector3:
			var y: float = v * float(top.call(u))
			var bulge := 0.34 * (1.0 - v * v) + 0.06 * VoxelVolume.value_noise(u * 9.0, v * 7.0, 3)
			return Vector3((u - 0.5) * 3.4, y - 0.06, (bulge if side == 0 else -bulge) - 0.3),
			func(_u: float, _v: float) -> String: return "snow",
			(func(u: float, v: float) -> bool: return not _man((u - 0.5) * 3.4, v * float(top.call(u)))) if hole else Callable())


## Is a point (across, up) inside a man with his arms out and a tall hat on?
static func _man(x: float, y: float) -> bool:
	var s := absf(x)
	var legs := y < 0.85 and absf(s - 0.16 - 0.1 * (0.85 - y)) < 0.1
	var trunk := y >= 0.8 and y < 1.45 and s < 0.25
	var arms := absf(y - 1.3 - s * 0.35) < 0.085 and s < 0.95
	var head := Vector2(s, y - 1.62).length() < 0.16
	var hat := absf(y - 1.77) < 0.035 and s < 0.32 or y > 1.75 and y < 2.16 and s < 0.19
	return legs or trunk or arms or head or hat


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if mode == WON:
		return [{"key": "say", "at": on_ice(Vector2(_kept())), "text": word("say_it")}]
	return [{"key": "ask", "at": _ask, "text": word("ask_again" if num("met") != 0 else "ask"), "reach": 1.5}] if mode == OFF else []


func use(key: String) -> void:
	if key == "say":
		_offer()
	elif num("met") != 0:
		say("rule")
	else:
		put("met", 1)
		show(word("met_title"), word("met_text"))


func chose(id_: String) -> void:
	if id_ in ["caught", "push"]:
		end(id_)


func _offer() -> void:
	ask(word("won_title"), word("won_text"), [{"id": "caught", "text": word("caught")}, {"id": "push", "text": word("push")}])


# ------------------------------------------------------------------ he goes, and goes on going

func near(dt: float, p: Vector3) -> void:
	_go_by(dt)
	match mode:
		OFF:
			_comes_on(p)
		SLIDES:
			_slides(dt, p)
		RESTS:
			_rests(dt, p)
		STANDS:
			_stands(p)
		CAUGHT:
			_runs_into_him(dt, p)


## It goes by, and looks where it goes.
func _go_by(dt: float) -> void:
	if mode in [CAUGHT, WON] or not (folks.has_person("runs") or has_thing("ball")):
		return
	var was := it_at()
	_runs += dt * rule("it_mps")
	var now := it_at()
	if flat(now, was) < 0.0001:
		return
	var to := StandIns.yaw_to(was, now)
	if folks.has_person("runs"):
		folks.move_person("runs", now, to, 0.0)
	if ended() != 0 and folks.has_person("waits"):      # side by side
		folks.move_person("waits", now + Vector3(cos(to), 0.0, -sin(to)) * 0.6, to, 0.0)
	var ball := get_thing("ball")
	if ball != null:
		var roll := Basis(Vector3.UP.cross(now - was).normalized(), fposmod(_runs / 0.15, TAU))
		ball.global_transform = Transform3D(roll, now + Vector3(0.0, 0.17, 0.0) - roll.y * 0.17)
		if not _dog.is_empty():                            # a length behind it, on its own side
			_dog["pos"] = on_ice(_along(line_2, maxf(_runs - 1.1, 0.0)))


func _says(key: String, text_key: String) -> void:         # once as long as he is on the ice
	if not _told.has(key):
		_told[key] = true
		tell(word(text_key))


func _comes_on(p: Vector3) -> void:
	var f := board.field(p)
	if not board.on(f):
		_out = true
		return
	if rocks.has(f) or absf(p.y - board.mid.y) > 3.0:
		return
	if ended() == 0 and num("met") == 0:                   # first he is to hear whom it is about
		_says("first", "first")
		return
	on = f
	pushes = 0
	_told = {}
	if not _out or not board.rim(f):                       # he stood there when it was loaded
		_rest_now()
		return
	_out = false
	var q := PoiBody.turn(Vector2(p.x - board.mid.x, p.z - board.mid.z), -board.yaw)
	_push(Vector2i(-signi(roundi(q.x / SIZE)), 0) if absf(q.x) > absf(q.y) else Vector2i(0, -signi(roundi(q.y / SIZE))), p)


func _push(way: Vector2i, p: Vector3) -> void:
	_from = p
	_gone = 0.0
	pushes += 1
	var to := slide(on, way, rocks)
	if ended() == 0 and not line.has(to):
		for i in range(1, absi(to.x - on.x) + absi(to.y - on.y)):
			if line.has(on + way * i):
				_says("past", "past")
	on = to
	mode = SLIDES
	sound("pe_step_snow_light_1", p, 2.0)
	sound("pl_ice_crack_%d" % (1 + pushes % 3), p, -8.0)


func _slides(dt: float, p: Vector3) -> void:
	var to := on_ice(Vector2(on))
	_gone += dt * rule("he_mps")
	var k := clampf(_gone / maxf(flat(_from, to), 0.01), 0.0, 1.0)
	_hold(p, _from.lerp(to, k))
	if k >= 1.0:
		_rest_now()
		_lands()


## He is where we say. Down he comes by himself.
func _hold(p: Vector3, to: Vector3) -> void:
	bear(Vector3(to.x - p.x, maxf(to.y - LIFT - p.y, 0.0), to.z - p.z))


func _rest_now() -> void:
	mode = RESTS
	_rest = 0.0
	_still = 0.0


## Whoever still leans the way he came stands first: one push is one push.
func _rests(dt: float, p: Vector3) -> void:
	var to := on_ice(Vector2(on))
	_rest += dt
	_still = _still + dt if flat(p, to) < 0.012 else 0.0
	_hold(p, to)
	if _still > 0.12 or _rest > 1.3:
		mode = STANDS


func _stands(p: Vector3) -> void:
	if not board.on(board.field(p)):
		_goes_off()
		return
	var to := on_ice(Vector2(on))
	var q := PoiBody.turn(Vector2(p.x - to.x, p.z - to.z), -board.yaw)
	if maxf(absf(q.x), absf(q.y)) < PUSH_M:
		return
	var way := Vector2i(signi(roundi(signf(q.x))), 0) if absf(q.x) > absf(q.y) else Vector2i(0, signi(roundi(signf(q.y))))
	if not board.on(on + way):                             # he walks off over the snow
		return
	if rocks.has(on + way):
		_rest_now()
		_says("bump", "bump")
	else:
		_push(way, p)


func _lands() -> void:
	sound("pe_step_snow_light_2", on_ice(Vector2(on)), 0.0)
	if ended() != 0:
		return
	if line.has(on):
		mode = CAUGHT
		gone("next")
		return
	if line_2.has(on):
		_says("dog", "beside")
	if pushes % 9 == 0:                                    # he goes to and fro as well by now
		_lose()
	_show_way()


func _goes_off() -> void:
	mode = OFF
	_out = true
	gone("next")
	if ended() == 0 and pushes > 0:
		_lose()
		_show_way()


func _lose() -> void:
	put("lost", mini(num("lost") + 1, 99))
	say("off" if num("lost") == 1 else ("rule" if num("lost") == 2 else "shown"))


## From the third time on a light lies where his next push is to end. Off the ice: where the first one from the gate does.
func _show_way() -> void:
	gone("next")
	if num("lost") < int(rule("shown_from")):
		return
	if mode == OFF:
		_light(slide(GATE, Vector2i(0, -1), rocks))
		return
	var way := way_to(on, rocks, line)
	if way.is_empty():
		_says("pocket", "pocket")
	else:
		_light(slide(on, way[0], rocks))


func _light(f: Vector2i) -> void:
	lamp("next", on_ice(Vector2(f)) + Vector3(0.0, 0.4, 0.0), "lamp", 2.4, 1.8)


## What was going to and fro has him before it, for the first time.
func _runs_into_him(dt: float, p: Vector3) -> void:
	var to := on_ice(Vector2(on))
	_hold(p, to)
	var k := float(line.find(on)) * SIZE
	var long := float(line.size() - 1) * SIZE
	var here := pingpong(_runs, long)
	_runs = move_toward(here, k, dt * rule("it_mps") * 1.3)
	_stand_by(to)
	if absf(_runs - k) < 0.75:
		put("won", 1)
		put("at", line.find(on))
		mode = WON
		cue("met", to, 2.0)
		_stand_by(to)
		_offer()


## It stands before whoever stands at `to`, and looks at him.
func _stand_by(to: Vector3) -> void:
	var d := (on_ice(Vector2(line[0])) - on_ice(Vector2(line[-1]))).normalized()
	var from := it_at() if mode != WON else to + d * 0.8
	var turn_ := StandIns.yaw_to(from, to) if flat(from, to) > 0.05 else yaw
	if folks.has_person("runs"):
		folks.move_person("runs", from, turn_, 0.0)
	if has_thing("ball"):
		get_thing("ball").global_position = from if mode != WON else to + d * 0.42
		if not _dog.is_empty():
			_dog["pos"] = from + d * 0.5
