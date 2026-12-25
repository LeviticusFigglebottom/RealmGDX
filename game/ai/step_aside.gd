class_name StepAside
extends RefCounted
## How one person gives another room (lane prod-motion): a sideways offset laid over where their own walk or stand has
## them, eased in and out with a person's own speed, so nobody is shoved, and it is gone again once the way is clear.
## Walkers pass each other on the right; whoever stands gives a player a pace; both get out of the way of somebody who
## comes on fast (a rider).

const SHOULDER_M := 0.8            # clear width between two people's middles as they pass
const SEE_M := 2.6                 # how far ahead a walker makes up their mind
const PLAYER_M := 1.25             # room given to a player who comes close (AI spec 2.7)
const FAST_MPS := 3.4              # a mover this fast is got out of the way of ...
const FAST_ROOM_M := 1.7           # ... by this much off their line
const FAST_AHEAD_S := 1.5
const MOST_M := 1.2
const PACE_MPS := 1.3
const HURRY_MPS := 3.0
const TOP_MPS := 14.0              # faster than any horse

var at := Vector2.ZERO             # the offset now
var v := Vector2.ZERO
var want := Vector2.ZERO
var hurry := false
var shove := Vector2.ZERO          # an outside wish (a horse's flank), good for `shove_s`
var shove_s := 0.0


## A mover's pace from where they were `dt` ago: smoothed, and none at all when they were set down elsewhere (nobody
## jumps out of the way of a player who has just arrived).
static func pace(v_was: Vector2, was: Vector2, now: Vector2, dt: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = pace_q26(v_was, was, now, dt)
	ValleyLife.QE("step_aside.pace", _qt)
	return _qr


static func pace_q26(v_was: Vector2, was: Vector2, now: Vector2, dt: float) -> Vector2:
	if dt <= 0.0:
		return v_was
	if was.distance_to(now) > TOP_MPS * dt + 0.3:
		return Vector2.ZERO
	return v_was.lerp((now - was) / dt, 1.0 - exp(-10.0 * dt))


## Where they would like to stand off to. `base` their own place, `dir` their way (ZERO: they stand), `movers` other
## people [{p: Vector2, v: Vector2, player: bool}], themselves not among them.
func think(base: Vector2, dir: Vector2, speed: float, movers: Array) -> void:
	var _qt := ValleyLife.QB()
	think_q26(base, dir, speed, movers)
	ValleyLife.QE("step_aside.think", _qt)


func think_q26(base: Vector2, dir: Vector2, speed: float, movers: Array) -> void:
	var w := Vector2.ZERO
	hurry = false
	var right := Vector2(-dir.y, dir.x)
	for m: Dictionary in movers:
		var p: Vector2 = m["p"]
		var rel := p - base
		var far := rel.length()
		var mv: Vector2 = m["v"]
		var fast := mv.length()
		if fast > FAST_MPS and far < fast * FAST_AHEAD_S + 1.0:
			var way := mv / fast
			var along := -rel.dot(way)
			var off := -rel - way * along
			if along > -1.0 and off.length() < FAST_ROOM_M:
				var side := off.normalized() if off.length() > 0.05 else Vector2(-way.y, way.x)
				var give := side * (FAST_ROOM_M - off.length())
				if give.length() > w.length():
					w = give
					hurry = true
			continue
		if far > SEE_M:
			continue
		if dir != Vector2.ZERO and speed > 0.2:
			var ahead := rel.dot(dir)
			var closing := speed - mv.dot(dir)
			if ahead < -0.4 or closing < 0.3:
				continue
			var lat := rel.dot(right)
			if absf(lat) < SHOULDER_M:
				var shift := lat + SHOULDER_M if lat < 0.3 else lat - SHOULDER_M
				if absf(shift) > w.length():
					w = right * shift
		elif bool(m["player"]) and far < PLAYER_M:
			var away := -rel / far if far > 0.01 else Vector2.RIGHT
			if PLAYER_M - far > w.length():
				w = away * (PLAYER_M - far)
	want = w.limit_length(MOST_M)


## One step of the offset toward what think() wants. Returns it.
func step(dt: float) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = step_q26(dt)
	ValleyLife.QE("step_aside.step", _qt)
	return _qr


func step_q26(dt: float) -> Vector2:
	var to := want
	var quick := hurry
	if shove_s > 0.0:
		shove_s -= dt
		to = shove
		quick = true
	if to == Vector2.ZERO and at.length_squared() < 1e-6 and v.length_squared() < 1e-4:
		at = Vector2.ZERO
		v = Vector2.ZERO
		return at
	var top := HURRY_MPS if quick else PACE_MPS
	v = v.move_toward(((to - at) * 5.0).limit_length(top), (20.0 if quick else 6.0) * dt)
	at += v * dt
	return at
