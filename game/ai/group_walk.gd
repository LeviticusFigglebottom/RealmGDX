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
	return at.size()


func clear() -> void:
	at.clear()
	vel.clear()
	face.clear()
	travelled.clear()


## Member `i` one step on: `place` where they belong now, `pace` how that place moves (m/s), `yaw` which way they face when
## they stand there, `most` the briskest they go. `turn`: how fast they turn at most (rad/s; a horse 2). `set_down`: put them there at once (they have only just come into sight).
func step(i: int, dt: float, place: Vector2, pace: Vector2, yaw: float, most: float, set_down := false, turn := 7.0) -> void:
	var zzt := Time.get_ticks_usec()
	while at.size() <= i:
		at.append(place)
		vel.append(pace)
		face.append(yaw)
		travelled.append(0.0)
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:38")
	place = WalkRound.outside(place)       # nobody camps in a tent's wall
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:39")
	while ways.size() <= i:
		ways.append(WalkRound.new())
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:41")
	var to := place - at[i]
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:42")
	if set_down or to.length() > JUMP_M:
		at[i] = place
		vel[i] = pace
		face[i] = yaw
		travelled[i] = 0.0
		return
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:48")
	if dt <= 0.0:
		travelled[i] = 0.0
		return
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:51")
	var want := (pace + to * 2.5).limit_length(most)
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:52")
	var by := ways[i].aim(at[i], place, dt)
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:53")
	if ways[i].bent and to.length() > 0.3:
		want = (by - at[i]).normalized() * maxf(want.length(), 0.6)
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:55")
	var v := vel[i].move_toward(want, EASE * maxf(1.0, most / 2.0) * dt)
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:56")
	if pace == Vector2.ZERO and to.length() < 0.03 and v.length() < 0.12:
		v = Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:58")
	vel[i] = v
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:59")
	at[i] = HandBars.slide(at[i], at[i] + v * dt, dt, ways[i].hands, ways[i]._over)      # lane DG: never into a wall
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:60")
	if HandBars.about(at[i]):
		HandBars.knock(at[i], v.normalized())
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:62")
	travelled[i] = v.length() * dt
	zzt = LoadTrace.zz(zzt, "group_walk.gd step:63")
	face[i] = PathWalk.turn(face[i], atan2(v.x, v.y) if v.length() > 0.25 else yaw, dt, turn)


func speed(i: int) -> float:
	var v := vel[i].length()
	return v if v > 0.04 else 0.0


## Their way in their own frame, for RigAnimator.local_vel.
func local_vel(i: int) -> Vector3:
	return Vector3(vel[i].x, 0.0, vel[i].y).rotated(Vector3.UP, -face[i])
