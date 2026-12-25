class_name ShotDepth
extends RefCounted
## How far off a shot is meant that has nobody under its crosshair. A shot is solved to pass through what the crosshair
## rests on, and beside a deer on the skyline that is the sky, 120 m out: an arrow meant to miss it by a hand went metres over
## its back. So a beast or foe near the crosshair gives the shot its distance, and nothing else: where the crosshair points is
## the player's own, nothing is drawn onto anybody.
##
## The distance is the one it will be at when the shot gets there, by how it runs now; the zone is the strip from its body
## to that place, FULL_DEG round it, and past that the distance goes over to the background's (GONE_DEG) without a step.
## Of several the one nearest the crosshair counts, again without a step from one to the next.

const FULL_DEG := 1.5
const GONE_DEG := 3.5
const REACH_M := 90.0             # further off nobody is asked about
const LATE_S := 3.0               # nor where he will be later than this
const SAMPLE_S := 0.1
const KEPT_S := 0.45

static var by_the_beast := true   # planted fault when false: the background's distance, as it was
static var fades := true          # planted fault when false: the zone has a hard edge

var _clock := 0.0
var _wait := 0.0
var _seen := {}                   # id -> [[time, middle], ...] oldest first


var _sight := {}                  # id -> when it was last in sight


## While something that flies in an arc is in his hand. `marks`: () -> [{id, mid: Vector3, half: float}].
func watch(dt: float, marks: Callable) -> void:
	_clock += dt
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = SAMPLE_S
	var now := {}
	for m: Dictionary in marks.call():
		var was: Array = _seen.get(m["id"], [])
		was.append([_clock, m["mid"]])
		while _clock - float(was[0][0]) > KEPT_S:
			was.pop_front()
		now[m["id"]] = was
	_seen = now
	for id: Variant in _sight.keys():
		if not now.has(id):
			_sight.erase(id)


func forget() -> void:
	_seen = {}
	_sight = {}
	_wait = 0.0


## How it moves, over the last few looks at it (m/s); one that was put somewhere else in between has no way of its own.
func way_of(id: Variant, mid: Vector3) -> Vector3:
	var was: Array = _seen.get(id, [])
	if was.is_empty() or _clock - float(was[0][0]) < 0.05:
		return Vector3.ZERO
	var v := (mid - (was[0][1] as Vector3)) / (_clock - float(was[0][0]))
	return v if v.length() < 25.0 else Vector3.ZERO


## Where its middle will be when a shot of `speed` from `from` gets there.
func meets(m: Dictionary, from: Vector3, speed: float) -> Vector3:
	var mid: Vector3 = m["mid"]
	var v := way_of(m["id"], mid)
	var at := mid
	for i in 4:
		at = mid + v * minf(LATE_S, Vector2(at.x - from.x, at.z - from.z).length() / maxf(speed, 1.0))
	return at


## Degrees from the crosshair's line to the strip between two places, seen from `lens`.
static func beside_deg(lens: Vector3, fwd: Vector3, a: Vector3, b: Vector3) -> float:
	var to := Basis.looking_at(fwd, Vector3.UP if absf(fwd.y) < 0.99 else Vector3.RIGHT).inverse()
	var p := to * (a - lens)
	var q := to * (b - lens)
	if p.z > -0.5 or q.z > -0.5:
		return 180.0
	return rad_to_deg(atan(Geometry2D.get_closest_point_to_segment(Vector2.ZERO, Vector2(p.x, p.y) / -p.z, Vector2(q.x, q.y) / -q.z).length()))


## The distance along the crosshair's line the shot is meant for; `far` is what lies behind. `sees` (mid) -> bool.
func along(lens: Vector3, fwd: Vector3, from: Vector3, speed: float, far: float, marks: Array, sees: Callable) -> float:
	if not by_the_beast:
		return far
	var sum := 0.0
	var weight := 0.0
	var most := 0.0
	for m: Dictionary in marks:
		var mid: Vector3 = m["mid"]
		if mid.distance_to(from) > REACH_M or (mid - lens).dot(fwd) < 1.0:
			continue
		var then := meets(m, from, speed)
		var off := maxf(0.0, beside_deg(lens, fwd, mid, then) - rad_to_deg(atan(float(m["half"]) / maxf(0.5, mid.distance_to(lens)))))
		# an even slope: eased at its ends it is half as steep again in the middle, and the shot rose 0.75 degrees for a tenth of the look
		var w := clampf(inverse_lerp(GONE_DEG, FULL_DEG, off), 0.0, 1.0) if fades else float(off < FULL_DEG)
		if w <= 0.0:
			continue
		if bool(sees.call(mid)):
			_sight[m["id"]] = _clock
		elif _clock - float(_sight.get(m["id"], -INF)) > KEPT_S or not _seen.has(m["id"]):      # (one that runs by behind a trunk is still the one he means)
			continue
		var k := w / pow(off + 0.25, 4.0)
		sum += k * minf(far, (then - lens).dot(fwd))
		weight += k
		most = maxf(most, w)
	return lerpf(far, sum / weight, most) if weight > 0.0 else far
