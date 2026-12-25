class_name GroupWalk
extends RefCounted
## People and beasts who travel together (lane prod-motion): each walks to their own place in the company on their own
## legs, at the company's pace and a little more for what they are short of it. Nobody is carried round a bend with the
## leader, nobody is set down on their place; `vel` is what the legs must play.

const JUMP_M := 8.0                # further from their place than this they were set down elsewhere, not left behind
const EASE := 4.0                  # m/s^2

var at := PackedVector2Array()
var vel := PackedVector2Array()
var face := PackedFloat32Array()
var travelled := PackedFloat32Array()      # metres walked in the last step


var ways: Array[WalkRound] = []            # each goes round what stands in the way by themselves


func size() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = size_q15()
	ValleyLife.QE("group_walk.size", _qt)
	return _qr


func size_q15() -> int:
	return at.size()


func clear() -> void:
	var _qt := ValleyLife.QB()
	clear_q15()
	ValleyLife.QE("group_walk.clear", _qt)


func clear_q15() -> void:
	at.clear()
	vel.clear()
	face.clear()
	travelled.clear()


## Member `i` one step on: `place` where they belong now, `pace` how that place moves (m/s), `yaw` which way they face when
## they stand there, `most` the briskest they go. `turn`: how fast they turn at most (rad/s; a horse 2). `set_down`: put them there at once (they have only just come into sight).
func step(i: int, dt: float, place: Vector2, pace: Vector2, yaw: float, most: float, set_down := false, turn := 7.0) -> void:
	var _qt := ValleyLife.QB()
	step_q15(i, dt, place, pace, yaw, most, set_down, turn)
	ValleyLife.QE("group_walk.step", _qt)


func step_q15(i: int, dt: float, place: Vector2, pace: Vector2, yaw: float, most: float, set_down := false, turn := 7.0) -> void:
	while at.size() <= i:
		at.append(place)
		vel.append(pace)
		face.append(yaw)
		travelled.append(0.0)
	place = WalkRound.outside(place)       # nobody camps in a tent's wall
	while ways.size() <= i:
		ways.append(WalkRound.new())
	var to := place - at[i]
	if set_down or to.length() > JUMP_M:
		at[i] = place
		vel[i] = pace
		face[i] = yaw
		travelled[i] = 0.0
		return
	if dt <= 0.0:
		travelled[i] = 0.0
		return
	var want := (pace + to * 2.5).limit_length(most)
	var by := ways[i].aim(at[i], place, dt)
	if ways[i].bent and to.length() > 0.3:
		want = (by - at[i]).normalized() * maxf(want.length(), 0.6)
	var v := vel[i].move_toward(want, EASE * maxf(1.0, most / 2.0) * dt)
	if pace == Vector2.ZERO and to.length() < 0.03 and v.length() < 0.12:
		v = Vector2.ZERO
	vel[i] = v
	at[i] = HandBars.slide(at[i], at[i] + v * dt, dt, ways[i].hands, ways[i]._over)      # lane DG: never into a wall
	if HandBars.about(at[i]):
		HandBars.knock(at[i], v.normalized())
	travelled[i] = v.length() * dt
	face[i] = PathWalk.turn(face[i], atan2(v.x, v.y) if v.length() > 0.25 else yaw, dt, turn)


func speed(i: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = speed_q15(i)
	ValleyLife.QE("group_walk.speed", _qt)
	return _qr


func speed_q15(i: int) -> float:
	var v := vel[i].length()
	return v if v > 0.04 else 0.0


## Their way in their own frame, for RigAnimator.local_vel.
func local_vel(i: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = local_vel_q15(i)
	ValleyLife.QE("group_walk.local_vel", _qt)
	return _qr


func local_vel_q15(i: int) -> Vector3:
	return Vector3(vel[i].x, 0.0, vel[i].y).rotated(Vector3.UP, -face[i])
