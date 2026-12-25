class_name GettingOn
extends RefCounted
## Getting on a horse, from where he stands beside her: a step or two up to her, the near foot into the iron, both hands on the
## saddle, he pushes off, stands in the iron, the far leg goes over her croup, and he lets himself down into the seat. At every
## tick something carries him: the floor, the iron, his hands or the seat (test_ride_pose HELD). RigAnimator plays it over the
## riding pose; places are hips_offset's (metres in the body's frame, whose root is where he will sit). Getting off is the same way
## backwards and quicker, ending where he will stand (RigAnimator._down_layer): there the root is his landing place, and `seat_at` off it.

const LONG_S := 1.4
const DOWN_S := 1.1
const LANDED := 0.32              # getting off: both feet are on the floor, and he may walk
const TURNED := 55.0              # degrees he turns his chest to her
const BESIDE := 0.62              # m from her middle he stands to get on
const BEHIND := 0.16              # and so far behind the seat
const OFF_FLOOR := 0.44           # when the far foot leaves the floor
const STEP_UP := 0.07             # m a foot is lifted in a step

var from := Vector3.ZERO          # his hips as he stood
var near := 1.0                   # the side he comes from: 1 her left, -1 her right
var turn := 0.0                   # rad: how he looked then
var floor_from := 0.0             # an ankle on the floor there, and beside her
var floor_by := 0.0
var seat_at := Vector3.ZERO       # getting off: from this frame's root to the body's
var bearing := 0.0                # getting off: the way he looks (world) until both feet are down
var back := false                 # he thinks better of it: down the way he came, faster
var iron := Vector3.INF           # his ankle over the iron as it hangs


func _init(from_: Vector3, turn_: float) -> void:
	from = from_
	turn = turn_
	near = -1.0 if from.x < 0.0 else 1.0


## `u` 0..1; `p` holds the riding pose and ends as it.
func lay(p: Dictionary, u: float, body: RigAnimator) -> void:
	var seat := VoxelRig.real_hips(p.get(&"hips_offset", Vector3.ZERO), body.leg_k, body.hips_rest)
	var by := Vector3(seat.x + near * minf(BESIDE, maxf(0.5, absf(from.x - seat.x))), from.y + floor_by - floor_from - 0.03, seat.z - BEHIND)
	if not iron.is_finite():
		iron = Vector3(seat.x + near * 0.34, seat.y - 0.83, seat.z + 0.05)
	var hips := from.lerp(by, smoothstep(0.0, 0.3, u))
	var over := smoothstep(0.46, 0.88, u)
	hips = Vector3(lerpf(hips.x, seat.x, over), lerpf(hips.y, seat.y, smoothstep(0.4, 0.84, u)) + 0.05 * sin(PI * clampf((u - 0.6) / 0.38, 0.0, 1.0)), lerpf(hips.z, seat.z, over))
	p[&"hips_offset"] = hips
	p[&"hips_abs"] = Vector3.ONE
	p.erase(&"plant")
	if u < 0.8:
		p.erase(&"astride")              # (his cloak would make room for a saddle that is not under him yet)
	p[&"cloak_heavy"] = Vector3(1.0 - smoothstep(0.8, 1.0, u), 0.0, 0.0)    # (it hangs by its weight, whatever his leg does under it)
	var in_seat := smoothstep(0.75, 1.0, u)
	var to_her := deg_to_rad(-near * TURNED)
	var yaw := turn * (1.0 - smoothstep(0.03, 0.32, u)) + to_her * smoothstep(0.1, 0.34, u) * (1.0 - smoothstep(0.6, 0.9, u))
	var ride: Vector3 = p.get(&"hips", Vector3.ZERO)
	p[&"hips"] = ride * in_seat + Vector3(0.0, rad_to_deg(yaw), 0.0)
	var bows := 20.0 * smoothstep(0.3, 0.5, u) * (1.0 - smoothstep(0.72, 0.95, u))
	p[&"torso"] = (p.get(&"torso", Vector3.ZERO) as Vector3) * smoothstep(0.3, 1.0, u) + Vector3(bows, 0.0, 0.0)
	p[&"head"] = (p.get(&"head", Vector3.ZERO) as Vector3) * smoothstep(0.3, 1.0, u) - Vector3(bows * 0.6, 0.0, 0.0)
	_legs(p, u, body, seat, by, yaw, to_her)
	_hands(p, u, body, seat)


func _legs(p: Dictionary, u: float, body: RigAnimator, seat: Vector3, by: Vector3, yaw: float, to_her: float) -> void:
	var n := "_l" if near > 0.0 else "_r"
	var f := "_r" if near > 0.0 else "_l"
	# The near foot: half a step, and from there up into the iron, where it stays as long as the leg reaches it.
	var n0 := _stand(from, turn, body, n, floor_from)
	var n1 := n0.lerp(_stand(by, to_her, body, n, floor_by), 0.6)
	var foot := _step(n0, n1, smoothstep(0.02, 0.14, u))
	if u > 0.25:
		var t := smoothstep(0.25, 0.4, u)
		foot = n1.lerp(iron, t) + Vector3(near * 0.1, 0.1, 0.0) * sin(PI * t)
	_leg(p, body, n, foot, yaw, Vector3.UP * 0.9, yaw * (0.7 if u > 0.4 else 1.0), 0.0, 1.0 - smoothstep(0.78, 1.0, u))
	# The far foot: the longer step up to her; it carries him while the other goes into the iron, then swings over her croup.
	var f0 := _stand(from, turn, body, f, floor_from)
	var f1 := _stand(by, to_her, body, f, floor_by)
	foot = _step(f0, f1, smoothstep(0.1, 0.25, u))
	var toe := 0.0
	if u > OFF_FLOOR:
		var way: Array[Vector3] = [f1, Vector3(by.x - near * 0.06, lerpf(f1.y, seat.y, 0.62), seat.z - 0.42), Vector3(seat.x + near * 0.2, seat.y + 0.14, seat.z - 0.6),
			Vector3(seat.x - near * 0.28, seat.y + 0.04, seat.z - 0.46), Vector3(seat.x - near * 0.4, seat.y - 0.4, seat.z)]
		var at := clampf((u - OFF_FLOOR) / (0.96 - OFF_FLOOR), 0.0, 1.0) * 4.0
		var i := mini(int(at), 3)
		foot = way[i].cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, 4)], at - i)
		toe = 40.0 * smoothstep(OFF_FLOOR, OFF_FLOOR + 0.08, u)
	_leg(p, body, f, foot, yaw, Vector3.DOWN * 0.5, yaw, toe, 1.0 - smoothstep(0.8, 1.0, u))


## Where a foot stands when his hips are at `at` and he looks along `yaw`.
static func _stand(at: Vector3, yaw: float, body: RigAnimator, sfx: String, floor_y: float) -> Vector3:
	var q := at + Basis(Vector3.UP, yaw) * Vector3((body.leg_at[sfx] as Vector3).x, 0.0, 0.0)
	return Vector3(q.x, floor_y, q.z)


static func _step(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3(0.0, STEP_UP * sin(PI * t), 0.0)


## Bends a leg so that the ankle is at `ankle`, or as near as it reaches. `lift`: which way the knee goes besides forward.
static func _leg(p: Dictionary, body: RigAnimator, sfx: String, ankle: Vector3, yaw: float, lift: Vector3, foot_yaw: float, toe: float, w: float) -> void:
	if w <= 0.0:
		return
	var hb := RigPoseKit._of_deg(p.get(&"hips", Vector3.ZERO))
	var hip := (p[&"hips_offset"] as Vector3) + hb * (body.leg_at[sfx] as Vector3)
	var a := body.leg_long.x
	var b := body.leg_long.y
	var to := ankle - hip
	var d := clampf(to.length(), absf(a - b) + 0.12, (a + b) * 0.997)
	var n := to.normalized()
	var knee_to := Basis(Vector3.UP, yaw) * Vector3(0.15 if sfx == "_l" else -0.15, 0.0, 1.0) + lift
	var pole := knee_to - n * knee_to.dot(n)
	pole = pole.normalized()
	var ca := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var knee := hip + (n * ca + pole * sqrt(1.0 - ca * ca)) * a
	var ux := pole.cross(n)
	var uy := (hip - knee).normalized()
	var up := Basis(ux, uy, ux.cross(uy))
	var ly := (knee - (hip + n * d)).normalized()
	var lo := Basis(ux, ly, ux.cross(ly))
	var ft := Basis(Vector3.UP, foot_yaw) * Basis(Vector3.RIGHT, deg_to_rad(toe))
	var want: Array[Basis] = [hb.inverse() * up, up.inverse() * lo, lo.inverse() * ft]
	var keys: Array[StringName] = [StringName("upper_leg" + sfx), StringName("lower_leg" + sfx), StringName("foot" + sfx)]
	for i in 3:
		var had := RigPoseKit._of_deg(p.get(keys[i], Vector3.ZERO))
		p[keys[i]] = RigPoseKit._deg(had.slerp(want[i].orthonormalized(), w).get_euler())


## Both hands on her as he comes to stand by her: low on the saddle, for the pommel is over his head there, and up it as he rises.
func _hands(p: Dictionary, u: float, body: RigAnimator, seat: Vector3) -> void:
	var takes := smoothstep(0.2 if seat_at == Vector3.ZERO else 0.27, 0.36, u)      # (getting off he lets go before he steps back)
	var rides := smoothstep(0.84, 1.0, u)
	var side_near := -1 if near > 0.0 else 1          # the hand on her hind side, once he has turned to her
	for side: int in [-1, 1]:
		var sfx := "_r" if side < 0 else "_l"
		var back := 1.0 - smoothstep(0.56, 0.74, u) if side == side_near else 0.0      # (off the cantle before his leg comes over it)
		var down := 1.0 - smoothstep(0.42, 0.68, u)
		var arm := body.on_saddle(p, seat, side, side_near, back, down)
		var press := body.on_saddle(p, seat, side, side_near, back, down, true, smoothstep(0.64, 0.78, u))         # over it he leans on his palms
		var reach := RigPoseKit.UPPER + RigPoseKit.LOWER + RigPoseKit.MAX_PROTRACT
		var hold := takes * (1.0 - smoothstep(reach + 1.0, reach + 2.0, float(arm["far"])))        # (a hand goes out to what it can touch, never toward it)
		var leans := smoothstep(0.46, 0.64, u)
		for b: String in ["upper_arm", "lower_arm", "hand", "shoulder"]:
			var k := StringName(b + sfx)
			var hangs := Vector3(0.0, 0.0, 5.0 * side) if b == "upper_arm" else Vector3.ZERO
			if b == "shoulder":
				p[k] = hangs.lerp((arm[k] as Vector3).lerp(press[k], leans), hold).lerp(p.get(k, Vector3.ZERO), rides)
			else:
				var q := RigPoseKit._of_deg(arm[k]).slerp(RigPoseKit._of_deg(press[k]), leans)
				q = RigPoseKit._of_deg(hangs).slerp(q, hold).slerp(RigPoseKit._of_deg(p.get(k, Vector3.ZERO)), rides)
				p[k] = RigPoseKit._deg(q.get_euler())
