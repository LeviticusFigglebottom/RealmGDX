class_name PathWalk
extends RefCounted
## One person's way along a polyline, walked in metres (lane prod-motion). Everybody who walks a planned path walks it
## with this, so nobody is ever set down on a waypoint: the place is a smooth function of the metres walked, which grow
## by speed x dt; the speed eases off the mark, eases down before the end, and corners are rounded.
##
## `pos` is the place, `dir` the way of travel there, `speed` how fast the body really moved in the last step (what the
## legs must play). `s` is the metres walked of `length`.

const ACCEL := 2.2                 # m/s^2 off the mark
const BRAKE := 2.6                 # m/s^2 into the stop
const CREEP := 0.22                # m/s the last centimetres are walked at
const ROUND_M := 0.5               # a corner is rounded over this much path before and after it
const AHEAD_M := 0.25              # the body looks this far along the path (turns begin before the corner)

var pts := PackedVector2Array()
var cum := PackedFloat32Array()
var length := 0.0
var s := 0.0
var v := 0.0                       # metres of path a second, eased
var pos := Vector2.ZERO
var dir := Vector2.ZERO
var speed := 0.0
var next := 0                      # the next point of the path given to start() that is still ahead
var hands := true                  # they open doors and climb fences (lane DG, HandBars)
var bend := true                   # false: a road's own way, which nobody builds on
var _given := PackedFloat32Array() # metres along of each point of that path
var _plan := PackedVector2Array()  # that path as it was given: asked again when a wall goes up or comes down
var _asked := -1                   # HandBars.version it was last asked at
var _bent := false
var _hint := 0


## Sets out on `path` from `from` (put before the path when it is not its first point). A walk in progress keeps its
## pace as far as the new way goes on in the old direction.
func start(path: PackedVector2Array, from: Vector2) -> void:
	var _qt := ValleyLife.QB()
	start_q20(path, from)
	ValleyLife.QE("path_walk.start", _qt)


func start_q20(path: PackedVector2Array, from: Vector2) -> void:
	next = 0
	_plan = path
	_lay(from)


## The way from `from` on through the points of the plan still ahead, round what hands put there (HandBars).
func _lay(from: Vector2) -> void:
	var _qt := ValleyLife.QB()
	_lay_q20(from)
	ValleyLife.QE("path_walk._lay", _qt)


func _lay_q20(from: Vector2) -> void:
	var was := dir * v
	_asked = HandBars.version
	var ahead := _plan.slice(next) if next > 0 else _plan
	var marks: Array[int] = []
	var path := HandBars.bend(ahead, from, hands, marks) if bend else ahead
	_bent = not marks.is_empty()
	pts = PackedVector2Array([from])
	cum = PackedFloat32Array([0.0])
	length = 0.0
	var at := PackedFloat32Array()
	for p: Vector2 in path:
		var d := p.distance_to(pts[pts.size() - 1])
		if d < 0.02:
			at.append(length)
			continue
		length += d
		pts.append(p)
		cum.append(length)
		at.append(length)
	_given.clear()
	for i in _plan.size():
		if i < next:
			_given.append(0.0)
		elif _bent:
			_given.append(at[marks[i - next]] if marks[i - next] >= 0 else 0.0)
		else:
			_given.append(at[i - next])
	s = 0.0
	_hint = 0
	pos = from
	speed = 0.0
	if pts.size() > 1:
		dir = (pts[1] - pts[0]).normalized()
		v = maxf(0.0, was.dot(dir))
	else:
		v = 0.0


## The place `at` metres along, with the corners as they are.
func point(at: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = point_q20(at)
	ValleyLife.QE("path_walk.point", _qt)
	return _qr


func point_q20(at: float) -> Vector2:
	var n := cum.size()
	if n < 2 or at <= 0.0:
		return pts[0] if n > 0 else pos
	if at >= length:
		return pts[n - 1]
	var i := clampi(_hint, 0, n - 2)
	while i > 0 and cum[i] > at:
		i -= 1
	while i < n - 2 and cum[i + 1] < at:
		i += 1
	_hint = i
	return pts[i].lerp(pts[i + 1], (at - cum[i]) / maxf(cum[i + 1] - cum[i], 1e-5))


## The same with the corners rounded: the mean of the path round `at`, over less of it near either end.
func rounded(at: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = rounded_q20(at)
	ValleyLife.QE("path_walk.rounded", _qt)
	return _qr


func rounded_q20(at: float) -> Vector2:
	var w := minf(ROUND_M, minf(at, length - at))
	if w <= 0.01:
		return point(at)
	return (point(at - w) + point(at - w * 0.5) + point(at) + point(at + w * 0.5) + point(at + w)) * 0.2


## Walks on for `dt` at `want` m/s (eased). False once the end is reached.
func step(dt: float, want: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = step_q20(dt, want)
	ValleyLife.QE("path_walk.step", _qt)
	return _qr


func step_q20(dt: float, want: float) -> bool:
	if dt <= 0.0:
		return not done()
	if _asked != HandBars.version and not _plan.is_empty():
		ask_again()
		if _asked != HandBars.version and HandBars.crosses(pos, pos + dir * 0.7, hands):
			v = 0.0                            # the others are thinking about it first: not into the new wall meanwhile
			speed = 0.0
			return true
	if HandBars.at(pos) == HandBars.CLIMB:
		want = minf(want, HandBars.CLIMB_MPS)
	if hands and HandBars.about(pos):
		HandBars.knock(pos, dir)
	var left := length - s
	var top := minf(want, maxf(CREEP, sqrt(2.0 * BRAKE * maxf(left, 0.0))))
	v = move_toward(v, top, (ACCEL if top > v else BRAKE * 1.6) * dt)
	s = minf(length, s + v * dt)
	_at(dt)
	return not done()


## A wall went up, came down, or the ground was dug: whoever has it in their way, or went round one that is gone, looks
## for their way anew from where they are.
func ask_again() -> void:
	var _qt := ValleyLife.QB()
	ask_again_q20()
	ValleyLife.QE("path_walk.ask_again", _qt)


func ask_again_q20() -> void:
	if not bend:
		_asked = HandBars.version
		return
	if not HandBars.may_ask():
		return
	_asked = HandBars.version
	if not _bent:
		var p := pos
		var hit := HandBars.barred(pos, hands)
		for i in range(next, _plan.size()):
			if hit:
				break
			hit = HandBars.crosses(p, _plan[i], hands)
			p = _plan[i]
		if not hit:
			return
	_lay(pos)


## Sets the walk to `at` metres without walking there (a figure that was not drawn).
func seek(at: float, pace: float) -> void:
	var _qt := ValleyLife.QB()
	seek_q20(at, pace)
	ValleyLife.QE("path_walk.seek", _qt)


func seek_q20(at: float, pace: float) -> void:
	s = clampf(at, 0.0, length)
	v = pace
	pos = rounded(s)
	while next < _given.size() and _given[next] <= s:
		next += 1
	var on := rounded(minf(length, s + AHEAD_M)) - pos
	if on.length_squared() > 1e-6:
		dir = on.normalized()


func _at(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_at_q20(dt)
	ValleyLife.QE("path_walk._at", _qt)


func _at_q20(dt: float) -> void:
	var p := rounded(s)
	speed = p.distance_to(pos) / dt
	pos = p
	while next < _given.size() and _given[next] <= s:
		next += 1
	var on := rounded(minf(length, s + AHEAD_M)) - p
	if on.length_squared() > 1e-4:
		dir = on.normalized()


func done() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = done_q20()
	ValleyLife.QE("path_walk.done", _qt)
	return _qr


func done_q20() -> bool:
	return s >= length - 0.004


## The height of somebody at `y` whose ground is now `ground`: a slope is walked as it is, a step (a stair, a bridge's
## deck, a sill) is climbed over a stride and not in one frame. Further than STEP_MOST off they were set down elsewhere.
const STEP_MOST := 0.7
static func climb(y: float, ground: float, speed: float, dt: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = climb_q20(y, ground, speed, dt)
	ValleyLife.QE("path_walk.climb", _qt)
	return _qr


static func climb_q20(y: float, ground: float, speed: float, dt: float) -> float:
	if absf(ground - y) > STEP_MOST or dt <= 0.0:
		return ground
	return move_toward(y, ground, (speed * 1.3 + 0.9) * dt)


## Turns `from` toward `to` (radians) the way a person turns: quickly from far off, easing in. At most `rate` rad/s.
static func turn(from: float, to: float, dt: float, rate := 7.0) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = turn_q20(from, to, dt, rate)
	ValleyLife.QE("path_walk.turn", _qt)
	return _qr


static func turn_q20(from: float, to: float, dt: float, rate := 7.0) -> float:
	var d := angle_difference(from, to)
	return wrapf(from + clampf(d * (1.0 - exp(-9.0 * dt)), -rate * dt, rate * dt), -PI, PI)
